import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/services/payment_service.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/functions.dart';
import 'package:really/screens/common/chat_screen.dart';

class JobReviewScreen extends StatefulWidget {
  final String bookingId;
  final String collection; // 'bookings' or 'signJobs'

  const JobReviewScreen({
    super.key,
    required this.bookingId,
    required this.collection,
  });

  @override
  State<JobReviewScreen> createState() => _JobReviewScreenState();
}

class _JobReviewScreenState extends State<JobReviewScreen> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final TextEditingController _additionalCompController =
      TextEditingController(text: "0.00");
  Map<String, dynamic>? data;
  Map<String, dynamic>? signJobData;
  String? signJobId;
  List<String> proofs = [];
  bool _isLoading = true;
  String? _freelancerPhotoURL;

  @override
  void initState() {
    super.initState();
    _fetchJobData();
  }

  @override
  void dispose() {
    _additionalCompController.dispose();
    super.dispose();
  }

  Future<void> _fetchJobData() async {
    try {
      final doc = await firestore
          .collection(widget.collection)
          .doc(widget.bookingId)
          .get();
      if (doc.exists) {
        final docData = doc.data() as Map<String, dynamic>;
        
        // If this is a main booking, check if there is an associated sign job
        if (widget.collection == 'bookings' && (docData['needsSignService'] == true)) {
          final signJobsQuery = await firestore
              .collection('signJobs')
              .where('bookingId', isEqualTo: widget.bookingId)
              .limit(1)
              .get();
          if (signJobsQuery.docs.isNotEmpty) {
            signJobData = signJobsQuery.docs.first.data();
            signJobId = signJobsQuery.docs.first.id;
          }
        }

        // Fetch the freelancer/wrangler's live profile photo.
        // This is the authoritative source — it works regardless of which fields
        // were or weren't stored in the booking/signJob document.
        final String? freelancerUid = (docData['freelancerId'] as String?)?.isNotEmpty == true
            ? docData['freelancerId'] as String
            : (docData['wranglerId'] as String?)?.isNotEmpty == true
                ? docData['wranglerId'] as String
                : null;

        if (freelancerUid != null) {
          try {
            final userDoc = await firestore.collection('users').doc(freelancerUid).get();
            if (userDoc.exists) {
              final uData = userDoc.data()!;
              // photoURL is the standard Firebase Auth mirror field.
              // Fall back through profileImage for legacy accounts.
              final fetchedPhoto = (uData['photoURL'] as String? ?? '').isNotEmpty
                  ? uData['photoURL'] as String
                  : (uData['profileImage'] as String? ?? '');
              if (fetchedPhoto.isNotEmpty) {
                _freelancerPhotoURL = fetchedPhoto;
              }
            }
          } catch (_) {
            // Non-critical — the avatar placeholder will be shown instead.
          }
        }

        setState(() {
          data = docData;
          final p = List<String>.from(data?['pickupProofs'] ?? []);
          final j = List<String>.from(data?['jobProofs'] ?? []);
          proofs = [...p, ...j];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      EasyLoading.showError("Failed to load job: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _approveJob() async {
    final double additionalComp =
        double.tryParse(_additionalCompController.text.trim()) ?? 0.0;

    String? additionalPaymentIntentId;

    if (additionalComp > 0) {
      EasyLoading.show(status: 'Setting up payment...');
      try {
        final user = FirebaseAuth.instance.currentUser;
        final String userEmail = user?.email ?? '';

        final String? paymentIntentId =
            await StripePaymentService().initPaymentSheet(
          amount: additionalComp,
          currency: 'usd',
          email: userEmail,
          bookingId: widget.bookingId,
        );

        if (paymentIntentId == null) {
          EasyLoading.showError('Could not initialize payment.');
          return;
        }

        final paymentResult =
            await StripePaymentService().presentPaymentSheet();
        if (!paymentResult.success) {
          if (paymentResult.message != 'Cancelled') {
            EasyLoading.showError(paymentResult.message ?? 'Payment failed');
          }
          return;
        }

        additionalPaymentIntentId = paymentResult.paymentIntentId;
      } catch (err) {
        EasyLoading.showError('Payment failed: $err');
        return;
      }
    }

    EasyLoading.show(status: 'Releasing Funds...');
    try {
      final rawPayout = widget.collection == 'signJobs'
          ? (data != null ? data!['wranglerPayout'] : 0.0)
          : (data != null ? data!['payoutAmount'] : 0.0);
      final double currentPayout = toDouble(rawPayout);
      final double newPayout = currentPayout + additionalComp;

      final Map<String, dynamic> updatePayload = {
        'status': 'Completed',
        'completedAt': FieldValue.serverTimestamp(),
        'additionalCompensation': additionalComp,
      };

      if (additionalPaymentIntentId != null) {
        updatePayload['additionalPaymentIntentId'] = additionalPaymentIntentId;
      }

      if (widget.collection == 'signJobs') {
        updatePayload['wranglerPayout'] = newPayout;
      } else {
        updatePayload['payoutAmount'] = newPayout;
      }

      await firestore
          .collection(widget.collection)
          .doc(widget.bookingId)
          .update(updatePayload);

      // Notify the Wrangler/Freelancer
      final String? freelancerId = data?['freelancerId'];
      final String? wranglerId = data?['wranglerId'];
      final String? receiverId =
          (freelancerId != null && freelancerId.isNotEmpty)
              ? freelancerId
              : wranglerId;

      if (receiverId != null && receiverId.isNotEmpty) {
        final String bonusMsg = additionalComp > 0
            ? " The broker also added \$${additionalComp.toStringAsFixed(2)} additional compensation!"
            : "";
        await sendNotification(
          userId: receiverId,
          title: "Job Approved & Completed",
          message:
              "The Broker has approved your photo submissions and released funds.$bonusMsg",
          type: "job_completed",
          bookingId: widget.bookingId,
          collection: widget.collection,
        );
      }

      EasyLoading.dismiss();
      if (mounted) {
        setState(() {
          data?['status'] = 'Completed';
          if (widget.collection == 'signJobs') {
            data?['wranglerPayout'] = newPayout;
          } else {
            data?['payoutAmount'] = newPayout;
          }
        });
        EasyLoading.showSuccess("Funds Released!");
      }
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Approval failed: $e");
    }
  }

  Future<void> _rejectJob() async {
    String rejectReason = "";
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Reject Submission"),
          content: TextField(
            onChanged: (val) => rejectReason = val,
            decoration: const InputDecoration(
              hintText: "Reason for rejection...",
            ),
            maxLines: 2,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Reject", style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      }
    );

    if (result != true || rejectReason.isEmpty) {
      if (result == true) EasyLoading.showError("Please provide a reason");
      return;
    }

    EasyLoading.show(status: 'Rejecting...');
    try {
      await firestore
          .collection(widget.collection)
          .doc(widget.bookingId)
          .update({
        'status': 'in_progress',
        'rejectReason': rejectReason,
      });

      final String? freelancerId = data?['freelancerId'];
      final String? wranglerId = data?['wranglerId'];
      final String? receiverId = (freelancerId != null && freelancerId.isNotEmpty)
              ? freelancerId
              : wranglerId;

      if (receiverId != null && receiverId.isNotEmpty) {
        await sendNotification(
          userId: receiverId,
          title: "Submission Rejected",
          message: "Broker requested changes: $rejectReason",
          type: "job_rejected",
          bookingId: widget.bookingId,
          collection: widget.collection,
        );
      }

      EasyLoading.dismiss();
      if (mounted) {
        setState(() {
          data?['status'] = 'in_progress';
        });
        EasyLoading.showSuccess("Job Rejected");
        Navigator.pop(context);
      }
    } catch(e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Rejection failed: $e");
    }
  }

  Future<void> _cancelJob() async {
    EasyLoading.show(status: 'Canceling and refunding...');
    try {
      final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable('cancelSignJob');
      await callable.call({'jobId': widget.bookingId});

      EasyLoading.dismiss();
      EasyLoading.showSuccess("Job canceled and refunded.");
      if (mounted) Navigator.pop(context);
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Cancellation failed: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: ReallyColors.slateDark,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (data == null) {
      return Scaffold(
        backgroundColor: ReallyColors.slateDark,
        appBar: AppBar(
          backgroundColor: ReallyColors.slateDark,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(
          child: Text(
            "Job data not found.",
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    final bool isSignJob = widget.collection == 'signJobs';
    final String title = isSignJob ? (data?['jobType'] ?? "Sign Job") : (data?['serviceTitle'] ?? "Untitled Job");
    
    // Address extraction for both standard jobs and sign jobs
    String mainAddressStr = "No Address";
    String secondaryAddressStr = ""; // Used for drop-off if it's a sign job
    
    if (isSignJob) {
      final bool isInstall = data?['isInstall'] as bool? ?? true;
      final String? mainAddress = data?['address'] as String?;
      final String? pAddress = data?['pickupAddress'] as String?;
      final String? dAddress = data?['dropoffAddress'] as String?;
      if (isInstall) {
        mainAddressStr = "Pickup: ${pAddress ?? 'No Address'}";
        secondaryAddressStr = "Install: ${mainAddress ?? dAddress ?? 'No Address'}";
      } else {
        mainAddressStr = "Pickup: ${mainAddress ?? pAddress ?? 'No Address'}";
        secondaryAddressStr = "Return to: ${dAddress ?? 'No Address'}";
      }
    } else {
      mainAddressStr = data?['serviceAddress'] ?? "No Address";
    }
    
    final String status = data?['status'] ?? "Unknown";
    final double price = isSignJob ? toDouble(data?['charge']) : toDouble(data?['servicePrice']);
    final String freelancerName = isSignJob ? (data?['wranglerName'] ?? "Unknown Wrangler") : (data?['freelancerName'] ?? "Unknown Ally");
    // Use the live-fetched photo URL (fetched directly from the user's profile doc)
    final String photoUrl = _freelancerPhotoURL ?? "";
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? ReallyColors.slateMedium : theme.colorScheme.surface;
    final cardBorder = isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.08);
    final textPrimary = theme.colorScheme.onSurface;
    final textSecondary = theme.colorScheme.onSurfaceVariant;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Job Details",
          style: TextStyle(
            color: textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          if (status != 'open' && freelancerName.isNotEmpty)
            IconButton(
              icon: Icon(Icons.chat_bubble_outline, color: textPrimary),
              onPressed: () {
                final String? freelancerId = data?['freelancerId'];
                final String? wranglerId = data?['wranglerId'];
                final String? receiverId =
                    (freelancerId != null && freelancerId.isNotEmpty)
                        ? freelancerId
                        : wranglerId;
                
                if (receiverId != null && receiverId.isNotEmpty) {
                  openNewScreen(
                    context,
                    ChatScreen(
                      jobId: widget.bookingId,
                      otherPartyName: freelancerName,
                      collection: widget.collection,
                      receiverId: receiverId,
                    ),
                  );
                }
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Job Info Context Card ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cardBorder),
                  boxShadow: [
                    if (!isDark)
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 16, color: ReallyColors.primaryOrange),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mainAddressStr,
                                style: TextStyle(color: textSecondary, fontSize: 14),
                              ),
                              if (secondaryAddressStr.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  secondaryAddressStr,
                                  style: TextStyle(color: textSecondary, fontSize: 14),
                                ),
                              ]
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: status == 'Completed' ? Colors.green.withValues(alpha: 0.2) : Colors.orange.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              color: status == 'Completed' ? Colors.green : Colors.orange,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          "\$${price.toStringAsFixed(2)}",
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),

              // --- Freelancer Context Card ---
              if (status != 'open' && freelancerName.isNotEmpty) ...[
                Text(
                  "Assigned To",
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cardBorder),
                    boxShadow: [
                      if (!isDark)
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                    ],
                  ),
                  child: Row(
                    children: [
                      ProfileImage(
                        photoURL: photoUrl,
                        size: 50,
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              freelancerName,
                              style: TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isSignJob ? "Sign Wrangler" : "Ally",
                              style: TextStyle(color: textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
              ] else ...[
                Text(
                  "Assigned To",
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cardBorder),
                  ),
                  child: Text(
                    "Waiting for a freelancer to claim this job.",
                    style: TextStyle(color: textSecondary, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 25),
              ],

              // --- Proofs Section ---
              Text(
                "Uploaded Proofs",
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              
              if (data?['completionMessage'] != null && data!['completionMessage'].toString().isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  margin: const EdgeInsets.only(bottom: 15),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Message / Links:",
                        style: TextStyle(
                            color: textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        data!['completionMessage'],
                        style: TextStyle(color: textPrimary),
                      ),
                    ],
                  ),
                ),
                
              if (proofs.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Text(
                      "No photos uploaded yet.",
                      style: TextStyle(color: textSecondary),
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1,
                  ),
                  itemCount: proofs.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () {
                        // Open fullscreen image viewer with pinch-to-zoom
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => _FullScreenImageViewer(
                              imageUrls: proofs,
                              initialIndex: index,
                            ),
                          ),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: CachedNetworkImage(
                          imageUrl: proofs[index],
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) => Container(
                            color: cardColor,
                            child: Icon(Icons.broken_image, color: textSecondary),
                          ),
                          placeholder: (context, url) => Container(
                            color: cardColor,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                
              const SizedBox(height: 40),

              // --- Actions Section ---
              if (status == 'Pending Approval')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.08),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.add_circle_outline,
                                  color: ReallyColors.primaryOrange, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                "Additional Compensation",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "Add extra compensation if you requested additional tasks or wish to add to the payout.",
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _additionalCompController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              prefixText: "\$ ",
                              prefixStyle: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color:
                                    Theme.of(context).colorScheme.onSurface,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.15),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.15),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: ReallyColors.primaryOrange,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ActionButton(
                      title: "Release Funds",
                      onPressed: _approveJob,
                    ),
                    const SizedBox(height: 10),
                    ActionButton(
                      title: "Reject Submission",
                      buttonColor: Colors.red.withValues(alpha: 0.1),
                      buttonTextColor: Colors.red,
                      onPressed: _rejectJob,
                    ),
                  ],
                )
              else if (widget.collection == 'signJobs' && status == 'open' && (data?['wranglerId'] == null || data?['wranglerId'].toString().isEmpty == true))
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      alignment: Alignment.center,
                      child: Text(
                        "Job is currently $status.",
                        style: TextStyle(color: textSecondary, fontStyle: FontStyle.italic),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ActionButton(
                      title: "Cancel Job & Refund",
                      buttonColor: Colors.red.withValues(alpha: 0.1),
                      buttonTextColor: Colors.redAccent,
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: theme.colorScheme.surface,
                            title: Text("Cancel Job", style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
                            content: Text("Are you sure you want to cancel this job? If you paid a service charge, it will be automatically refunded.", style: TextStyle(color: textSecondary)),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text("No", style: TextStyle(color: textPrimary)),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text("Yes, Cancel", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await _cancelJob();
                        }
                      },
                    ),
                  ],
                )
              else if (status != 'Completed')
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  alignment: Alignment.center,
                  child: Text(
                    "Job is currently $status.",
                    style: TextStyle(color: textSecondary, fontStyle: FontStyle.italic),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.green.withValues(alpha: 0.5)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 8),
                      Text(
                        "Funds Released",
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

              if (signJobData != null && (signJobData!['wranglerId'] != null && signJobData!['wranglerId'].toString().isNotEmpty))
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: ActionButton(
                    title: "Chat with Sign Wrangler",
                    buttonColor: Colors.transparent,
                    buttonTextColor: ReallyColors.deepBlue,
                    onPressed: () {
                      openNewScreen(
                        context,
                        ChatScreen(
                          jobId: signJobId!,
                          otherPartyName: signJobData!["wranglerName"] ?? "Sign Wrangler",
                          collection: 'signJobs',
                          receiverId: signJobData!['wranglerId'],
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen, swipeable, pinch-to-zoom image viewer
class _FullScreenImageViewer extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const _FullScreenImageViewer({
    required this.imageUrls,
    required this.initialIndex,
  });

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${_currentIndex + 1} / ${widget.imageUrls.length}',
          style: const TextStyle(color: Colors.white),
        ),
        centerTitle: true,
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.imageUrls.length,
        onPageChanged: (i) => setState(() => _currentIndex = i),
        itemBuilder: (context, index) {
          return InteractiveViewer(
            panEnabled: true,
            minScale: 0.8,
            maxScale: 5.0,
            child: Center(
              child: CachedNetworkImage(
                imageUrl: widget.imageUrls[index],
                fit: BoxFit.contain,
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
                errorWidget: (context, url, error) => const Center(
                  child: Icon(Icons.broken_image, color: Colors.white, size: 48),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

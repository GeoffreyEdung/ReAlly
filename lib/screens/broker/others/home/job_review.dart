import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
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
  Map<String, dynamic>? data;
  Map<String, dynamic>? signJobData;
  String? signJobId;
  List<String> proofs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchJobData();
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
            signJobData = signJobsQuery.docs.first.data() as Map<String, dynamic>;
            signJobId = signJobsQuery.docs.first.id;
          }
        }

        setState(() {
          data = docData;
          proofs = List<String>.from(data?['jobProofs'] ?? []);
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
    EasyLoading.show(status: 'Approving...');
    try {
      await firestore
          .collection(widget.collection)
          .doc(widget.bookingId)
          .update({'status': 'Completed'});

      // Notify the Wrangler/Freelancer
      final String? freelancerId = data?['freelancerId'];
      final String? wranglerId = data?['wranglerId'];
      final String? receiverId =
          (freelancerId != null && freelancerId.isNotEmpty)
              ? freelancerId
              : wranglerId;

      if (receiverId != null && receiverId.isNotEmpty) {
        await sendNotification(
          userId: receiverId,
          title: "Job Approved & Completed",
          message:
              "The Broker has approved your photo submissions. Great job!",
          type: "job_completed",
          bookingId: widget.bookingId,
        );
      }

      EasyLoading.dismiss();
      if (mounted) {
        EasyLoading.showSuccess("Job Approved!");
        Navigator.pop(context);
      }
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Approval failed: $e");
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

    return Scaffold(
      backgroundColor: ReallyColors.slateDark,
      appBar: AppBar(
        backgroundColor: ReallyColors.slateDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Job Details",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
            onPressed: () {
              final String? freelancerId = data?['freelancerId'];
              final String? wranglerId = data?['wranglerId'];
              final String? receiverId =
                  (freelancerId != null && freelancerId.isNotEmpty)
                      ? freelancerId
                      : wranglerId;
              final String otherPartyName = data?["freelancerName"] ?? data?["wranglerName"] ?? "Freelancer";
              
              if (receiverId != null) {
                openNewScreen(
                  context,
                  ChatScreen(
                    jobId: widget.bookingId,
                    otherPartyName: otherPartyName,
                    collection: widget.collection,
                    receiverId: receiverId,
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Uploaded Proofs",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (data?['completionMessage'] != null && data!['completionMessage'].toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: ReallyColors.slateMedium,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Ally's Message / Link:",
                        style: TextStyle(
                            color: ReallyColors.semiTransparent2,
                            fontSize: 12,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        data!['completionMessage'],
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            if (proofs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  "No photos uploaded yet.",
                  style: TextStyle(color: ReallyColors.semiTransparent2),
                ),
              ),
            if (proofs.isNotEmpty)
              Expanded(
                child: GridView.builder(
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: proofs.length,
                  itemBuilder: (context, index) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        proofs[index],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Container(
                          color: Colors.grey,
                          child: const Icon(Icons.error),
                        ),
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: Colors.grey[800],
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 20),
            ActionButton(
              title: "Job Completed (Release Funds)",
              onPressed: _approveJob,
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
    );
  }
}

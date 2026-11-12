import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/screens/broker/others/home/schedule_service.dart';
import 'package:really/screens/common/chat_screen.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/pricing_calculator.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/sanitizer.dart';

import 'package:url_launcher/url_launcher.dart';

class ProfilePreviewScreen extends StatefulWidget {
  final String freelancerId;
  final Map<String, dynamic>? freelancerData;

  const ProfilePreviewScreen({
    super.key,
    required this.freelancerId,
    this.freelancerData,
  });

  @override
  State<ProfilePreviewScreen> createState() => _ProfilePreviewScreenState();
}

class _ProfilePreviewScreenState extends State<ProfilePreviewScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isSaved = false;
  bool _isLoading = true;
  late Future<Map<String, dynamic>?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _checkIfSaved();
    _profileFuture = widget.freelancerData != null
        ? Future.value(widget.freelancerData)
        : _firestore
            .collection("users")
            .doc(widget.freelancerId)
            .get()
            .then((doc) => doc.data());
  }

  Future<void> _checkIfSaved() async {
    try {
      final brokerId = _auth.currentUser?.uid;
      if (brokerId == null) return;
      final doc = await _firestore
          .collection('users')
          .doc(brokerId)
          .collection('saved_allies')
          .doc(widget.freelancerId)
          .get();
      setState(() {
        _isSaved = doc.exists;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleSaveAlly(Map<String, dynamic> allyData) async {
    try {
      final brokerId = _auth.currentUser!.uid;
      final allyRef = _firestore
          .collection('users')
          .doc(brokerId)
          .collection('saved_allies')
          .doc(widget.freelancerId);

      if (_isSaved) {
        await allyRef.delete();
        EasyLoading.showSuccess('Removed from My Allies');
        setState(() => _isSaved = false);
      } else {
        await allyRef.set(Sanitizer.sanitizeMap({
          'savedAt': FieldValue.serverTimestamp(),
          'allyName': allyData['fullName'] ?? '',
          'allyPhotoURL': allyData['photoURL'],
          'categories': allyData['serviceTags'] ?? [],
        }));
        EasyLoading.showSuccess('Saved to My Allies!');
        setState(() => _isSaved = true);
      }
    } catch (e) {
      EasyLoading.showError('Failed to update My Allies');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text("Profile not found.")),
          );
        }

        final data = snapshot.data!;
        final String fullName = data["fullName"] ?? "";
        final String about = data["about"] ?? "";
        final List<String> tags = List<String>.from(data["serviceTags"] ?? []);
        final String? photoURL = data["photoURL"];
        final List<Map<String, dynamic>> packages =
            List<Map<String, dynamic>>.from(data["packages"] ?? []);
        final String serviceAddress = data["serviceAddress"] ?? "";
        final double serviceRadius =
            (data["serviceRadius"] as num? ?? 25).toDouble();
        final List<String> portfolioUrls =
            List<String>.from(data["portfolio"] ?? []);
        final String videoLink1 = data["videoLink1"] ?? "";
        final String videoLink2 = data["videoLink2"] ?? "";
        final bool isSelf = widget.freelancerId == _auth.currentUser?.uid;
        final bool isWrangler = data['userType'] == 'signWrangler';
        final String driversLicenseUrl =
            data["driversLicenseURL"] ?? data["driversLicense"] ?? "";
        final String insuranceDocUrl =
            data["insuranceDocURL"] ?? data["insuranceURL"] ?? "";

        final createdAt = data["createdAt"];
        String activeSince = "Recently";
        if (createdAt is Timestamp) {
          final date = createdAt.toDate();
          final months = [
            "Jan",
            "Feb",
            "Mar",
            "Apr",
            "May",
            "Jun",
            "Jul",
            "Aug",
            "Sep",
            "Oct",
            "Nov",
            "Dec"
          ];
          activeSince = "${months[date.month - 1]} ${date.year}";
        } else if (createdAt is String) {
          activeSince = createdAt.split('T')[0];
        }

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(isWrangler ? "Wrangler Profile" : "Profile",
                style: const TextStyle(fontSize: 18)),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            actions: [
              if (_isSaved && !isWrangler)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Chip(
                    label: Text(
                      'My Ally',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.surface,
                          fontSize: 12),
                    ),
                    backgroundColor: Colors.green,
                    avatar: Icon(Icons.star,
                        color: Theme.of(context).colorScheme.surface, size: 16),
                  ),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar
                ProfileImage(photoURL: photoURL, size: 110),
                const SizedBox(height: 16),

                // Name
                Text(
                  fullName,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  "Active since $activeSince",
                  style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 12),

                // Service tags
                if (tags.isNotEmpty && !isWrangler)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: tags
                        .map((tag) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                tag,
                                style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontSize: 12),
                              ),
                            ))
                        .toList(),
                  ),

                // Service area
                if (serviceAddress.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '$serviceAddress  •  ${serviceRadius.toStringAsFixed(0)} mi',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey.shade500),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),

                // Ask Question / Message
                if (!isSelf)
                  ActionButton(
                    title: isWrangler
                        ? 'Message Wrangler'
                        : 'Ask this Ally a Question',
                    onPressed: () async {
                      EasyLoading.show();
                      try {
                        final brokerId = _auth.currentUser!.uid;
                        final allyId = widget.freelancerId;
                        final inquiryId = "inquiry_${brokerId}_$allyId";
                        final String providerName =
                            context.read<AppProvider>().userName;
                        final brokerName =
                            providerName.isNotEmpty ? providerName : "Broker";

                        await _firestore
                            .collection('bookings')
                            .doc(inquiryId)
                            .set(
                                Sanitizer.sanitizeMap({
                                  'agentId': brokerId,
                                  'freelancerId': allyId,
                                  'agentName': brokerName,
                                  'freelancerName': fullName,
                                  'freelancerType':
                                      isWrangler ? 'Sign Wrangler' : 'Ally',
                                  'serviceAddress': 'General Inquiry',
                                  'serviceTitle': 'Inquiry',
                                  'status': 'inquiry',
                                  'paymentStatus': 'none',
                                  'servicePrice': 0.0,
                                  'payoutAmount': 0.0,
                                  'lastMessageTime':
                                      FieldValue.serverTimestamp(),
                                }),
                                SetOptions(merge: true));

                        EasyLoading.dismiss();
                        if (!context.mounted) return;

                        openNewScreen(
                            context,
                            ChatScreen(
                              jobId: inquiryId,
                              otherPartyName: fullName,
                              receiverId: allyId,
                            ));
                      } catch (e) {
                        EasyLoading.dismiss();
                        EasyLoading.showError("Failed to open chat");
                      }
                    },
                    buttonColor: Colors.white,
                    buttonTextColor: ReallyColors.deepBlue,
                  ),
                const SizedBox(height: 28),

                // About
                if (about.isNotEmpty) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: const Text('About',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      about,
                      style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.onSurface,
                          height: 1.6),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                // Video Links
                if ((videoLink1.isNotEmpty || videoLink2.isNotEmpty) &&
                    !isWrangler) ...[
                  if (videoLink1.isNotEmpty)
                    ActionButton(
                      title: 'Watch Video Link 1',
                      onPressed: () async {
                        String urlString = videoLink1.trim();
                        if (!urlString.startsWith('http://') &&
                            !urlString.startsWith('https://')) {
                          urlString = 'https://$urlString';
                        }
                        final url = Uri.parse(urlString);
                        if (await canLaunchUrl(url)) {
                          await launchUrl(url,
                              mode: LaunchMode.externalApplication);
                        } else {
                          EasyLoading.showError("Could not open link");
                        }
                      },
                      buttonColor: Colors.red.withValues(alpha: 0.1),
                      buttonTextColor: Colors.red,
                    ),
                  if (videoLink1.isNotEmpty) const SizedBox(height: 12),
                  if (videoLink2.isNotEmpty)
                    ActionButton(
                      title: 'Watch Video Link 2',
                      onPressed: () async {
                        String urlString = videoLink2.trim();
                        if (!urlString.startsWith('http://') &&
                            !urlString.startsWith('https://')) {
                          urlString = 'https://$urlString';
                        }
                        final url = Uri.parse(urlString);
                        if (await canLaunchUrl(url)) {
                          await launchUrl(url,
                              mode: LaunchMode.externalApplication);
                        } else {
                          EasyLoading.showError("Could not open link");
                        }
                      },
                      buttonColor: Colors.red.withValues(alpha: 0.1),
                      buttonTextColor: Colors.red,
                    ),
                  const SizedBox(height: 28),
                ],

                // Portfolio
                if (portfolioUrls.isNotEmpty && !isWrangler) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: const Text('Portfolio',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 90,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: portfolioUrls.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (ctx, i) => GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => _FullScreenImageViewer(
                                imageUrls: portfolioUrls,
                                initialIndex: i,
                              ),
                            ),
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: portfolioUrls[i],
                            width: 90,
                            height: 90,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              width: 90,
                              height: 90,
                              color: Colors.grey[200],
                              child: const Center(
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              width: 90,
                              height: 90,
                              color: Colors.grey[300],
                              child:
                                  const Icon(Icons.error, color: Colors.grey),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                if (isWrangler) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: const Text('Stats & Documents',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),

                  // Fetch and display Jobs Completed for Wrangler
                  FutureBuilder<QuerySnapshot>(
                    future: _firestore
                        .collection('signJobs')
                        .where('wranglerId', isEqualTo: widget.freelancerId)
                        .where('status', isEqualTo: 'Completed')
                        .get(),
                    builder: (context, snapshot) {
                      final int completedCount =
                          snapshot.data?.docs.length ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle,
                                color: Colors.green, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              "Jobs Completed: $completedCount",
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  if (driversLicenseUrl.isNotEmpty) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text("Driver's License",
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 13)),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (_) => Dialog(
                            child: InteractiveViewer(
                              child: CachedNetworkImage(
                                  imageUrl: driversLicenseUrl,
                                  fit: BoxFit.contain),
                            ),
                          ),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: driversLicenseUrl,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => const Text(
                              "Could not load license",
                              style: TextStyle(color: Colors.red)),
                        ),
                      ),
                    ),
                  ] else
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text("No driver's license on file.",
                          style: TextStyle(color: Colors.red, fontSize: 13)),
                    ),
                  const SizedBox(height: 20),

                  // Insurance Document
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Liability Insurance",
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 13)),
                  ),
                  const SizedBox(height: 8),
                  if (insuranceDocUrl.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (_) => Dialog(
                            child: InteractiveViewer(
                              child: CachedNetworkImage(
                                  imageUrl: insuranceDocUrl,
                                  fit: BoxFit.contain),
                            ),
                          ),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: insuranceDocUrl,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => const Text(
                              "Could not load insurance doc",
                              style: TextStyle(color: Colors.red)),
                        ),
                      ),
                    )
                  else
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text("No insurance document on file.",
                          style: TextStyle(color: Colors.red, fontSize: 13)),
                    ),
                  const SizedBox(height: 20),
                ],

                // Packages & Pricing
                if (!isWrangler) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: const Text('Packages & Pricing',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),
                  if (packages.isEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'No packages listed yet.',
                        style: TextStyle(
                            fontSize: 13, color: Colors.grey.shade500),
                      ),
                    )
                  else
                    Column(
                      children: packages.map((pkg) {
                        final String category =
                            pkg['category'] as String? ?? 'Service';
                        final double pkgPrice =
                            (pkg['price'] as num? ?? 0).toDouble();

                        // Sign fee is already baked into the package price by the freelancer — Broker sees clean price only
                        final double brokerTotal = pkgPrice;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      category,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '\$${brokerTotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                ],

                const SizedBox(height: 36),

                // Book this Ally button — stays on this profile screen
                if (!isSelf && !isWrangler)
                  ActionButton(
                    title: 'Select Packages & Book',
                    onPressed: () {
                      if (packages.isNotEmpty) {
                        _showPackagePicker(
                          context,
                          allyId: widget.freelancerId,
                          allyName: fullName,
                          packages: packages,
                          isSaved: _isSaved,
                          freelancerType: data['userType'] ?? 'ally',
                        );
                      } else {
                        // No packages — go straight to scheduling
                        final provider = context.read<AppProvider>();
                        provider.freelancerType = data['userType'] ?? 'ally';
                        provider.freelancerId = widget.freelancerId;
                        provider.servicePrice =
                            (data['servicePrice'] as num? ?? 0).toDouble();
                        provider.isMyAlly = _isSaved;
                        openNewScreen(context, const ScheduleServiceScreen());
                      }
                    },
                    buttonColor: ReallyColors.primaryOrange,
                    buttonTextColor: Colors.white,
                  ),
                if (!isSelf && !isWrangler) const SizedBox(height: 16),

                // Save/Remove My Ally button
                if (!isSelf && !_isLoading && !isWrangler)
                  ActionButton(
                    title:
                        _isSaved ? 'Remove from My Allies' : 'Save as My Ally',
                    onPressed: () => _toggleSaveAlly(data),
                    buttonColor: _isSaved ? Colors.red : ReallyColors.deepBlue,
                  ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Shows an inline package picker bottom sheet — user stays on this profile.
  void _showPackagePicker(
    BuildContext context, {
    required String allyId,
    required String allyName,
    required List<Map<String, dynamic>> packages,
    required bool isSaved,
    required String freelancerType,
  }) {
    Set<int> selectedIndices = {};

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setModalState) {
            double totalServicePrice = 0;
            bool anyNeedsSignFee = false;

            for (int i in selectedIndices) {
              final pkg = packages[i];
              final double pkgPrice = (pkg['price'] as num? ?? 0).toDouble();
              totalServicePrice += pkgPrice;
              if (PricingCalculator.requiresSignFee(
                  pkg['category'] as String? ?? '')) {
                anyNeedsSignFee = true;
              }
            }

            final double brokerTotal = totalServicePrice;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Select packages from $allyName",
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Select one or more services for this job.",
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: packages.length,
                        itemBuilder: (context, index) {
                          final pkg = packages[index];
                          final String category =
                              pkg['category'] as String? ?? 'Unknown';
                          final double pkgPrice =
                              (pkg['price'] as num? ?? 0).toDouble();

                          final double displayPrice = pkgPrice;
                          final bool isSelected =
                              selectedIndices.contains(index);

                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(category,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w500)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('\$${displayPrice.toStringAsFixed(2)}'),
                              ],
                            ),
                            value: isSelected,
                            activeColor: ReallyColors.primaryOrange,
                            onChanged: (bool? value) {
                              setModalState(() {
                                if (value == true) {
                                  selectedIndices.add(index);
                                } else {
                                  selectedIndices.remove(index);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total: \$${brokerTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedIndices.isEmpty
                                ? Colors.grey
                                : ReallyColors.primaryOrange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: selectedIndices.isEmpty
                              ? null
                              : () {
                                  final List<String> selectedTitles =
                                      selectedIndices
                                          .map((i) =>
                                              packages[i]['category']
                                                  as String? ??
                                              'Unknown')
                                          .toList();

                                  final provider = context.read<AppProvider>();
                                  provider.freelancerType = freelancerType;
                                  provider.freelancerId = allyId;
                                  provider.servicePrice = brokerTotal;
                                  provider.serviceTitle =
                                      selectedTitles.join(' + ');
                                  provider.isMyAlly = isSaved;
                                  provider.needsSignService = anyNeedsSignFee;

                                  Navigator.pop(
                                      context); // close bottom sheet only
                                  openNewScreen(
                                      context, const ScheduleServiceScreen());
                                },
                          child: const Text("Continue"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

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
                  child:
                      Icon(Icons.broken_image, color: Colors.white, size: 48),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

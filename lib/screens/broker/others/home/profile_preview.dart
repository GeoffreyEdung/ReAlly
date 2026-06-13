import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/profile_image.dart';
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
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!;
        final String fullName = data["fullName"] ?? "";
        final String about = data["about"] ?? "";
        final List<String> tags =
            List<String>.from(data["serviceTags"] ?? []);
        final String? photoURL = data["photoURL"];
        final List<Map<String, dynamic>> packages =
            List<Map<String, dynamic>>.from(data["packages"] ?? []);
        final String serviceAddress = data["serviceAddress"] ?? "";
        final double serviceRadius =
            (data["serviceRadius"] as num? ?? 25).toDouble();
        final List<String> portfolioUrls =
            List<String>.from(data["portfolio"] ?? []);
        final String videoReel = data["videoReel"] ?? "";

        final createdAt = data["createdAt"];
        String activeSince = "Recently";
        if (createdAt is Timestamp) {
          final date = createdAt.toDate();
          final months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
          activeSince = "${months[date.month - 1]} ${date.year}";
        } else if (createdAt is String) {
          activeSince = createdAt.split('T')[0];
        }

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: const Text("Profile", style: TextStyle(fontSize: 18)),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            actions: [
              if (_isSaved)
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
                        color: Theme.of(context).colorScheme.surface,
                        size: 16),
                  ),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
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
                if (tags.isNotEmpty)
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

                // Ask Question
                ActionButton(
                  title: 'Ask this Ally a Question',
                  onPressed: () async {
                    EasyLoading.show();
                    try {
                      final brokerId = _auth.currentUser!.uid;
                      final allyId = widget.freelancerId;
                      final inquiryId = "inquiry_${brokerId}_$allyId";
                      final brokerName = context.read<AppProvider>().userData?['fullName'] ?? "Broker";

                      await _firestore.collection('bookings').doc(inquiryId).set(Sanitizer.sanitizeMap({
                        'agentId': brokerId,
                        'freelancerId': allyId,
                        'agentName': brokerName,
                        'freelancerName': fullName,
                        'serviceAddress': 'General Inquiry',
                        'lastMessageTime': FieldValue.serverTimestamp(),
                      }), SetOptions(merge: true));

                      EasyLoading.dismiss();
                      if (!context.mounted) return;
                      
                      openNewScreen(
                          context,
                          ChatScreen(
                            jobId: inquiryId,
                            otherPartyName: fullName,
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
                          color:
                              Theme.of(context).colorScheme.onSurface,
                          height: 1.6),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                // Video Reel
                if (videoReel.isNotEmpty) ...[
                  ActionButton(
                    title: 'Watch Video Reel',
                    onPressed: () async {
                      final url = Uri.parse(videoReel);
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url, mode: LaunchMode.externalApplication);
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
                if (portfolioUrls.isNotEmpty) ...[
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
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: 10),
                      itemBuilder: (ctx, i) => ClipRRect(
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
                            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          ),
                          errorWidget: (context, url, error) => Container(
                            width: 90,
                            height: 90,
                            color: Colors.grey[300],
                            child: const Icon(Icons.error),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                // Packages & Pricing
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
                      final bool hasSignFee =
                          PricingCalculator.requiresSignFee(category);
                      // Broker sees service price + $49 sign fee baked in
                      final double brokerTotal = pkgPrice +
                          (hasSignFee
                              ? PricingCalculator.signServiceCharge
                              : 0);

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
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    category,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14),
                                  ),
                                  if (hasSignFee)
                                    Text(
                                      'Includes sign service',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade500),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              '\$${brokerTotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),

                const SizedBox(height: 36),

                // Save/Remove My Ally button
                if (!_isLoading)
                  ActionButton(
                    title: _isSaved
                        ? 'Remove from My Allies'
                        : 'Save as My Ally',
                    onPressed: () => _toggleSaveAlly(data),
                    buttonColor:
                        _isSaved ? Colors.red : ReallyColors.deepBlue,
                  ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}

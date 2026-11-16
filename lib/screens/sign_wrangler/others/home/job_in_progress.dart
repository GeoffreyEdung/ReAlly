import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/job_map.dart';
import 'package:really/screens/common/chat_screen.dart';
import 'package:really/screens/sign_wrangler/others/home/upload_image.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class JobInProgressScreen extends StatefulWidget {
  final String bookingId;
  const JobInProgressScreen({super.key, required this.bookingId});

  @override
  State<JobInProgressScreen> createState() => _JobInProgressScreenState();
}

class _JobInProgressScreenState extends State<JobInProgressScreen> {
  @override
  Widget build(BuildContext context) {


    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          "Job details",
          style: TextStyle(fontSize: 18),
        ),
        actions: [
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('signJobs')
            .doc(widget.bookingId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("Job details not found"));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;

          final bool isInstall = data['isInstall'] as bool? ?? true;
          String? mainAddress = data['address'] as String?;
          String? pAddress = data['pickupAddress'] as String?;
          String? dropoffAddress = data['dropoffAddress'] as String?;
          String pickupStr = '';
          String dropoffStr = '';
          
          if (isInstall) {
            pickupStr = pAddress ?? 'No Address';
            dropoffStr = mainAddress ?? dropoffAddress ?? 'No Address';
          } else {
            pickupStr = mainAddress ?? pAddress ?? 'No Address';
            dropoffStr = dropoffAddress ?? 'No Address';
          }
          if (pickupStr.isEmpty) pickupStr = 'No Address';
          if (dropoffStr.isEmpty) dropoffStr = 'No Address';

          return SingleChildScrollView(
            child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.only(top: 20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () async {
                          final String targetAddr =
                              dropoffStr.isNotEmpty && dropoffStr != 'No Address'
                                  ? dropoffStr
                                  : pickupStr;
                          final Uri mapUrl = (pickupStr.isNotEmpty &&
                                  pickupStr != 'No Address' &&
                                  dropoffStr.isNotEmpty &&
                                  dropoffStr != 'No Address')
                              ? Uri.parse(
                                  'https://www.google.com/maps/dir/?api=1&origin=${Uri.encodeComponent(pickupStr)}&destination=${Uri.encodeComponent(dropoffStr)}')
                              : Uri.parse(
                                  'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(targetAddr)}');
                          if (await canLaunchUrl(mapUrl)) {
                            await launchUrl(mapUrl,
                                mode: LaunchMode.externalApplication);
                          }
                        },
                        child: JobMap(
                          pickupAddress: pickupStr,
                          dropoffAddress: dropoffStr,
                        ),
                      ),
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () async {
                          final String targetAddr =
                              dropoffStr.isNotEmpty && dropoffStr != 'No Address'
                                  ? dropoffStr
                                  : pickupStr;
                          final Uri mapUrl = (pickupStr.isNotEmpty &&
                                  pickupStr != 'No Address' &&
                                  dropoffStr.isNotEmpty &&
                                  dropoffStr != 'No Address')
                              ? Uri.parse(
                                  'https://www.google.com/maps/dir/?api=1&origin=${Uri.encodeComponent(pickupStr)}&destination=${Uri.encodeComponent(dropoffStr)}')
                              : Uri.parse(
                                  'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(targetAddr)}');
                          if (await canLaunchUrl(mapUrl)) {
                            await launchUrl(mapUrl,
                                mode: LaunchMode.externalApplication);
                          }
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(
                            color: ReallyColors.primaryOrange
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: ReallyColors.primaryOrange
                                    .withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.directions,
                                  size: 16, color: ReallyColors.primaryOrange),
                              const SizedBox(width: 6),
                              Text(
                                (pickupStr.isNotEmpty &&
                                        pickupStr != 'No Address' &&
                                        dropoffStr.isNotEmpty &&
                                        dropoffStr != 'No Address')
                                    ? "Open Turn-by-Turn Route in Maps"
                                    : "View Pin in Google Maps",
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: ReallyColors.primaryOrange,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        data['brokerageName'] ?? 'Independent',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold, color: ReallyColors.primaryOrange),
                      ),
                      Text(
                        "License: ${data['brokerLicense'] ?? 'N/A'}",
                        style: const TextStyle(
                            fontSize: 11, color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Pickup Address',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        pickupStr,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        isInstall ? 'Install Address' : 'Drop-off Address',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        dropoffStr,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        data['scheduledDateTime'] != null
                            ? DateFormat('EEE, MMM d • h:mm a')
                                .format((data['scheduledDateTime'] as Timestamp).toDate())
                            : 'No Time Specified',
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                      const SizedBox(height: 30),
                      const Text(
                        'Notes',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data['notes'] ?? 'No notes provided',
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                      const SizedBox(height: 30),
                      const Text(
                        'Offer',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '\$${(data['wranglerPayout'] ?? 0).toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (data['status'] == 'Completed') ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.green.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle,
                              color: Colors.green, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Job Approved & Completed",
                                  style: TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Payout of \$${(data['wranglerPayout'] ?? 0).toStringAsFixed(2)} has been released to your Stripe account.",
                                  style: const TextStyle(
                                      color: Colors.green, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (data['status'] == 'Pending Approval') ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        "Work submitted. Awaiting broker approval.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 16,
                            color: Colors.green,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
                if (data['status'] == 'in_progress' && data['rejectReason'] != null && data['rejectReason'].toString().isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20),
                              SizedBox(width: 8),
                              Text(
                                "Changes Requested",
                                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            data['rejectReason'],
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                if (data['brokerId'] != null && data['status'] != 'Completed')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 15),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: ReallyColors.primaryOrange),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        openNewScreen(
                          context,
                          ChatScreen(
                            jobId: widget.bookingId,
                            otherPartyName: data['brokerageName'] ?? "Broker",
                            collection: 'signJobs',
                            receiverId: data['brokerId'],
                          ),
                        );
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_bubble_outline, color: ReallyColors.primaryOrange),
                          SizedBox(width: 10),
                          Text(
                            "Message Broker",
                            style: TextStyle(
                              color: ReallyColors.primaryOrange,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (data['status'] != 'Pending Approval' && data['status'] != 'Completed') ...[
                  if (data['status'] != 'Sign Picked Up')
                    ActionButton(
                      title: isInstall ? "Upload Pickup Photos" : "Upload Removal Photos",
                      onPressed: () {
                        context.read<AppProvider>().setBookingId(widget.bookingId);
                        openNewScreen(
                            context,
                            UploadImageScreen(
                                bookingId: widget.bookingId, uploadType: 'pickup'));
                      },
                    )
                  else
                    ActionButton(
                      title: isInstall ? "Upload Final Install Photos" : "Upload Drop-off Photos",
                      onPressed: () {
                        context.read<AppProvider>().setBookingId(widget.bookingId);
                        openNewScreen(
                            context,
                            UploadImageScreen(
                                bookingId: widget.bookingId, uploadType: 'final'));
                      },
                    ),
                ],
                if ((data['status'] == 'Pending Approval' || data['status'] == 'Completed') && data['jobProofs'] != null && (data['jobProofs'] as List).isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Submitted Photos',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: (data['jobProofs'] as List).length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                    ),
                    itemBuilder: (context, i) {
                      final url = (data['jobProofs'] as List)[i];
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey.withValues(alpha: 0.1),
                            child: const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey.withValues(alpha: 0.1),
                            child: const Icon(Icons.broken_image, size: 20, color: Colors.grey),
                          ),
                        ),
                      );
                    },
                  ),
                ]
              ],
            ),
          ),
        );
        },
      ),
    );
  }
}

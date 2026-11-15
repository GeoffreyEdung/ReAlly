import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/job_map.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/screens/common/chat_screen.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:url_launcher/url_launcher.dart';

class JobPendingScreen extends StatefulWidget {
  final String bookingId;
  const JobPendingScreen({super.key, required this.bookingId});

  @override
  State<JobPendingScreen> createState() => _JobPendingScreenState();
}

class _JobPendingScreenState extends State<JobPendingScreen> {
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

          final DateTime? scheduledDateTime =
              (data['scheduledDateTime'] as Timestamp?)?.toDate();
          final String formattedDate = scheduledDateTime != null
              ? DateFormat('EEE, MMM d • h:mm a').format(scheduledDateTime)
              : 'Date TBD';

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
              child: Column(
                children: [
                  Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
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
                          height: 180,
                        ),
                      ),
                      const SizedBox(height: 12),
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
                      const SizedBox(height: 24),
                      const Text(
                        'Brokerage',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold, color: ReallyColors.primaryOrange),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        data['brokerageName'] ?? 'Independent',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, color: ReallyColors.deepBlue),
                      ),
                      const SizedBox(height: 30),
                      const Text(
                        'Pickup Address',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      GestureDetector(
                        onTap: () async {
                          if (pickupStr.isNotEmpty && pickupStr != 'No Address') {
                            final url = Uri.parse(
                                'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(pickupStr)}');
                            if (await canLaunchUrl(url)) {
                              await launchUrl(url, mode: LaunchMode.externalApplication);
                            }
                          }
                        },
                        child: Text(
                          pickupStr,
                          style: TextStyle(
                              color: pickupStr != 'No Address'
                                  ? ReallyColors.deepBlue
                                  : ReallyColors.semiTransparent2,
                              decoration: pickupStr != 'No Address'
                                  ? TextDecoration.underline
                                  : TextDecoration.none),
                        ),
                      ),
                      const SizedBox(height: 30),
                      Text(
                        isInstall ? 'Install Address' : 'Drop-off Address',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      GestureDetector(
                        onTap: () async {
                          if (dropoffStr.isNotEmpty && dropoffStr != 'No Address') {
                            final url = Uri.parse(
                                'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(dropoffStr)}');
                            if (await canLaunchUrl(url)) {
                              await launchUrl(url, mode: LaunchMode.externalApplication);
                            }
                          }
                        },
                        child: Text(
                          dropoffStr,
                          style: TextStyle(
                              color: dropoffStr != 'No Address'
                                  ? ReallyColors.deepBlue
                                  : ReallyColors.semiTransparent2,
                              decoration: dropoffStr != 'No Address'
                                  ? TextDecoration.underline
                                  : TextDecoration.none),
                        ),
                      ),
                      const SizedBox(height: 40),
                      const Text(
                        'Date and time',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        formattedDate,
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                      const SizedBox(height: 40),
                      const Text(
                        'Notes',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        data['notes'] ?? 'No notes provided',
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                      const SizedBox(height: 40),
                      const Text(
                        'Offer',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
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
                const SizedBox(height: 50),
                if (data['brokerId'] != null)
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
                // Show different buttons based on how the job arrived
                if (data['status'] == 'pending_acceptance') ...[
                  // DIRECTLY BOOKED: show Accept / Reject
                  ActionButton(
                    title: "Accept Job",
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('signJobs')
                          .doc(widget.bookingId)
                          .update({
                        'status': 'claimed',
                        'claimedAt': FieldValue.serverTimestamp(),
                      });

                      if (data['brokerId'] != null) {
                        await sendNotification(
                          userId: data['brokerId'],
                          title: 'Wrangler Accepted Your Job',
                          message:
                              'Your sign job at ${data['address']} has been accepted.',
                          type: 'sign_accepted',
                          bookingId: widget.bookingId,
                        );
                      }

                      await removeJobNotifications(widget.bookingId);

                      if (context.mounted) {
                        showSuccessDialog(
                            context: context,
                            successMessage: 'Job accepted! You will find it in your Pending tab.',
                            onTap: () {
                              openSignWranglerBottomTabsScreen(context);
                            });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  ActionButton(
                    title: 'Reject Job',
                    buttonColor: Colors.transparent,
                    buttonTextColor: Colors.red,
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('signJobs')
                          .doc(widget.bookingId)
                          .update({'status': 'Rejected'});

                      if (data['brokerId'] != null) {
                        await sendNotification(
                          userId: data['brokerId'],
                          title: 'Wrangler Rejected Your Job',
                          message:
                              'The wrangler has declined the sign job at ${data['address']}. Please find another wrangler.',
                          type: 'sign_rejected',
                          bookingId: widget.bookingId,
                        );
                      }

                      await removeJobNotifications(widget.bookingId);

                      if (context.mounted) {
                        showSuccessDialog(
                            context: context,
                            successMessage: 'Job declined. The broker has been notified.',
                            onTap: () {
                              openSignWranglerBottomTabsScreen(context);
                            });
                      }
                    },
                  ),
                ] else ...[
                  // CLAIMED FROM OPEN POOL: show Start Job / Release Job
                  ActionButton(
                    title: "Start Job",
                    onPressed: () async {
                      EasyLoading.show(status: 'Starting job...');
                      try {
                        await FirebaseFirestore.instance
                            .collection('signJobs')
                            .doc(widget.bookingId)
                            .update({'status': 'in_progress'});

                        if (data['brokerId'] != null) {
                          await sendNotification(
                            userId: data['brokerId'],
                            title: 'Wrangler Started Your Sign Job',
                            message:
                                'Your sign job at ${data['address']} is now in progress.',
                            type: 'sign_in_progress',
                            bookingId: widget.bookingId,
                          );
                        }

                        EasyLoading.dismiss();
                        if (context.mounted) {
                          showSuccessDialog(
                              context: context,
                              successMessage: 'Job started! Mark it complete when done.',
                              onTap: () {
                                openSignWranglerBottomTabsScreen(context);
                              });
                        }
                      } catch (e) {
                        EasyLoading.dismiss();
                        EasyLoading.showError('Failed to start job');
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  ActionButton(
                    title: 'Release Job',
                    buttonColor: Colors.transparent,
                    buttonTextColor: ReallyColors.deepBlue,
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('signJobs')
                          .doc(widget.bookingId)
                          .update({
                        'status': 'open',
                        'wranglerId': '',
                        'wranglerName': '',
                        'claimedAt': null,
                      });

                      if (data['brokerId'] != null) {
                        await sendNotification(
                          userId: data['brokerId'],
                          title: 'Wrangler Released Your Sign Job',
                          message:
                              'The wrangler released the sign job at ${data['address']}. It is back in the open pool.',
                          type: 'sign_released',
                          bookingId: widget.bookingId,
                        );
                      }

                      if (context.mounted) {
                        showSuccessDialog(
                            context: context,
                            successMessage: 'Job released back to the job board.',
                            onTap: () {
                              openSignWranglerBottomTabsScreen(context);
                            });
                      }
                    },
                  ),
                ],
              ],
              ),
            ),
          );
        },
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/screens/common/chat_screen.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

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
                      const SizedBox(height: 40),
                      const Text(
                        'Address',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        data['address'] ?? 'No Address',
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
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

                // Show different actions based on job status
                if (data['status'] == 'pending_acceptance') ...[
                  // DIRECT BOOKING — Wrangler must Accept or Reject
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
                          title: '✅ Wrangler Accepted Your Booking',
                          message:
                              'Your sign job at ${data['address']} has been accepted.',
                          type: 'sign_accepted',
                          bookingId: widget.bookingId,
                        );
                      }

                      if (context.mounted) {
                        showSuccessDialog(
                          context: context,
                          successMessage: 'Job accepted! You can now message the broker.',
                          onTap: () {
                            openSignWranglerBottomTabsScreen(context);
                          },
                        );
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
                          title: '❌ Wrangler Rejected Your Booking',
                          message:
                              'The wrangler rejected the sign job at ${data['address']}. Please book another wrangler.',
                          type: 'sign_rejected',
                          bookingId: widget.bookingId,
                        );
                      }

                      if (context.mounted) {
                        showSuccessDialog(
                          context: context,
                          successMessage: 'Job rejected. The broker has been notified.',
                          onTap: () {
                            openSignWranglerBottomTabsScreen(context);
                          },
                        );
                      }
                    },
                  ),
                ] else ...[
                  // OPEN POOL JOB (claimed) — Wrangler starts or releases
                  ActionButton(
                    title: "Start Job",
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('signJobs')
                          .doc(widget.bookingId)
                          .update({'status': 'in_progress'});

                      if (data['brokerId'] != null) {
                        await sendNotification(
                          userId: data['brokerId'],
                          title: '✅ Wrangler Started Your Sign Job',
                          message:
                              'Your sign job at ${data['address']} is now in progress.',
                          type: 'sign_in_progress',
                          bookingId: widget.bookingId,
                        );
                      }

                      if (context.mounted) {
                        showSuccessDialog(
                          context: context,
                          successMessage: 'Job started! Mark it complete when done.',
                          onTap: () {
                            openSignWranglerBottomTabsScreen(context);
                          },
                        );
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
                          title: '⚠️ Wrangler Released Your Sign Job',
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
                          },
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ));
        },
      ),
    );
  }
}

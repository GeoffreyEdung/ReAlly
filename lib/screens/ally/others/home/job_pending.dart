import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/pricing_calculator.dart';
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
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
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
                        "${data['brokerageName'] ?? 'Independent'} (Lic: ${data['brokerLicense'] ?? 'N/A'})",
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
                        data['serviceAddress'] ?? 'No Address',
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
                        data['serviceTime'] ?? 'No Time Specified',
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
                        data['serviceDescription'] ?? 'No notes provided',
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
                        '\$${(data['servicePrice'] ?? 0).toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                      if (data['payoutAmount'] != null) ...[
                        const SizedBox(height: 20),
                        const Text(
                          'Your Payout',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: ReallyColors.primaryOrange),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '\$${(data['payoutAmount'] as num).toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: ReallyColors.primaryOrange,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 50),
                if (data['status'] == 'Awaiting Approval' || data['status'] == 'Pending Approval') ...[
                  Text(
                    "A ${PricingCalculator.getFeePercentageText(data['isMyAlly'] ?? false)} fee will be charged if you accept this offer",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  ActionButton(
                      title: "Accept",
                      onPressed: () async {
                        await FirebaseFirestore.instance
                            .collection('bookings')
                            .doc(widget.bookingId)
                            .update({'status': 'In Progress'});

                        // NOTIFY BROKER
                        if (data['agentId'] != null) {
                          await sendNotification(
                            userId: data['agentId'],
                            title: "Job Accepted",
                            message:
                                "Your job at ${data['serviceAddress']} has been accepted.",
                            type: "status_update",
                            bookingId: widget.bookingId,
                          );
                        }

                        if (context.mounted) {
                          showSuccessDialog(
                              context: context,
                              successMessage:
                                  "You have successfully accepted this offer",
                              onTap: () {
                                openAllyBottomTabsScreen(context);
                              });
                        }
                      }),
                  const SizedBox(height: 10),
                  ActionButton(
                      title: "Reject",
                      buttonColor: Colors.transparent,
                      buttonTextColor: ReallyColors.deepBlue,
                      onPressed: () async {
                        await FirebaseFirestore.instance
                            .collection('bookings')
                            .doc(widget.bookingId)
                            .update({'status': 'Rejected'});

                        // NOTIFY BROKER
                        if (data['agentId'] != null) {
                          await sendNotification(
                            userId: data['agentId'],
                            title: "Job Rejected",
                            message:
                                "Your job at ${data['serviceAddress']} was rejected.",
                            type: "status_update",
                            bookingId: widget.bookingId,
                          );
                        }

                        if (context.mounted) {
                          showSuccessDialog(
                              context: context,
                              successMessage:
                                  "You have successfully rejected this offer",
                              onTap: () {
                                openAllyBottomTabsScreen(context);
                              });
                        }
                      }),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        "Job is ${data['status']}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ActionButton(
                    title: "Go Back",
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
                const SizedBox(height: 30),
              ],
            ),
          ));
        },
      ),
    );
  }
}

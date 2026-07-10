import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/sanitizer.dart';

class RejectReasonScreen extends StatelessWidget {
  final String bookingId;
  const RejectReasonScreen({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context) {
    final TextEditingController reasonController = TextEditingController();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text(
          'Review',
          style: TextStyle(
            fontSize: 18,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Reasons for rejecting',
              style: TextStyle(
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 15),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(4),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                controller: reasonController,
                maxLines: 6,
                style: const TextStyle(fontSize: 14),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Type here',
                  hintStyle: TextStyle(color: ReallyColors.semiTransparent2),
                ),
              ),
            ),
            const SizedBox(height: 60),
            ActionButton(
              title: "Submit",
              onPressed: () async {
                if (reasonController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Please provide a reason")));
                  return;
                }

                // 1. Update Booking
                await FirebaseFirestore.instance
                    .collection('bookings')
                    .doc(bookingId)
                    .update(Sanitizer.sanitizeMap({
                  'status': 'Action Required',
                  'rejectReason': reasonController.text,
                }));

                // 2. Notify Freelancer
                final bookingDoc = await FirebaseFirestore.instance
                    .collection('bookings')
                    .doc(bookingId)
                    .get();
                final freelancerId = bookingDoc.data()?['freelancerId'];

                if (freelancerId != null) {
                  await sendNotification(
                    userId: freelancerId,
                    title: "Revisions Required",
                    message:
                        "The agent requested revisions for your job. Reason: ${reasonController.text}",
                    type: "rejected",
                    bookingId: bookingId,
                  );
                }

                if (context.mounted) {
                  showSuccessDialog(
                    context: context,
                    successMessage: "Your review has been sent",
                    onTap: () {
                      openBrokerBottomTabsScreen(context);
                    },
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

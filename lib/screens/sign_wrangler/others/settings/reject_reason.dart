import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/screens/sign_wrangler/others/home/upload_image.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class RejectReasonScreen extends StatelessWidget {
  final String bookingId;
  const RejectReasonScreen({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text(
          'Reject reason',
          style: TextStyle(
            fontSize: 18,
          ),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .doc(bookingId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("Reason not found"));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final reason = data['rejectReason'] ?? "No reason provided.";

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Reason for rejection',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        reason,
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 60),
                ActionButton(
                    title: "Resubmit",
                    onPressed: () {
                      context.read<AppProvider>().setBookingId(bookingId);
                      openNewScreen(context, UploadImageScreen(bookingId: bookingId));
                    })
              ],
            ),
          );
        },
      ),
    );
  }
}

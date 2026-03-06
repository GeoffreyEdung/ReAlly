import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/components/secondary/for-broker/booking_summary_card.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class SecondPaymentSummaryScreen extends StatefulWidget {
  final String bookingId;
  const SecondPaymentSummaryScreen({super.key, required this.bookingId});

  @override
  State<SecondPaymentSummaryScreen> createState() =>
      _SecondPaymentSummaryScreenState();
}

class _SecondPaymentSummaryScreenState
    extends State<SecondPaymentSummaryScreen> {
  double price = 0;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('bookings')
          .doc(widget.bookingId)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text("Booking not found")),
          );
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final String title = data['serviceTitle'] ?? "No Title";
        final String address = data['serviceAddress'] ?? "No Address";
        final double price = (data['servicePrice'] ?? 0).toDouble();
        final String type = data['freelancerType'] ?? "Standard";

        final Timestamp? ts = data['serviceDateTime'];
        final String formattedDate = ts != null
            ? DateFormat("MMMM d, yyyy 'at' h:mm a").format(ts.toDate())
            : 'No date specified';

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Payment Summary',
              style: TextStyle(fontSize: 18),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Summary Card
                BookingSummaryCard(
                  title: title,
                  address: address,
                  dateTime: formattedDate,
                  type: type,
                ),
                const SizedBox(height: 30),

                const Text(
                  'Price',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Base", style: TextStyle(fontSize: 16)),
                    Text(
                      "\$${price.toStringAsFixed(2)}",
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: Colors.black12),
                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Total",
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "\$${price.toStringAsFixed(2)}",
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),

                const SizedBox(height: 50),

                ActionButton(
                  title: "Pay now",
                  onPressed: () async {
                    try {
                      await FirebaseFirestore.instance
                          .collection('bookings')
                          .doc(widget.bookingId)
                          .update({
                        'status': 'Completed',
                        'paymentStatus': 'Paid',
                        'completedAt': FieldValue.serverTimestamp(),
                      });

                      // NOTIFY FREELANCER
                      final bookingDoc = await FirebaseFirestore.instance
                          .collection('bookings')
                          .doc(widget.bookingId)
                          .get();
                      final freelancerId = bookingDoc.data()?['freelancerId'];
                      if (freelancerId != null) {
                        await sendNotification(
                          userId: freelancerId,
                          title: "Job Completed & Paid",
                          message:
                              "Your work at ${bookingDoc.data()?['serviceAddress']} has been approved and paid.",
                          type: "completed",
                          bookingId: widget.bookingId,
                        );
                      }

                      if (context.mounted) {
                        showSuccessDialog(
                          context: context,
                          successMessage: "Payment successful",
                          onTap: () {
                            openBrokerBottomTabsScreen(context);
                          },
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text("Error processing payment")));
                      }
                    }
                  },
                ),
                SizedBox(height: 20),
                Text(
                  "Payment will be deducted from your PayPal account",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ReallyColors.semiTransparent2),
                )
              ],
            ),
          ),
        );
      },
    );
  }
}

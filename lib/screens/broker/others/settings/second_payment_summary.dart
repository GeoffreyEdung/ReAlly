import 'package:flutter/material.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/components/secondary/for-broker/booking_summary_card.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class SecondPaymentSummaryScreen extends StatefulWidget {
  const SecondPaymentSummaryScreen({super.key});

  @override
  State<SecondPaymentSummaryScreen> createState() =>
      _SecondPaymentSummaryScreenState();
}

class _SecondPaymentSummaryScreenState
    extends State<SecondPaymentSummaryScreen> {
  final double price = 200.00;

  @override
  Widget build(BuildContext context) {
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
            const BookingSummaryCard(
              title: "Drone Photography",
              address: "128 Main St",
              dateTime: "April 30, 2025 at 1:00 PM",
              type: "Twilight Shots",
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
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
              onPressed: () {
                showSuccessDialog(
                  context: context,
                  successMessage: "Payment successful",
                  onTap: () {
                    openBrokerBottomTabsScreen(context);
                  },
                );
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
  }
}

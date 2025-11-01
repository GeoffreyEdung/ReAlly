import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/secondary/for-broker/booking_summary_card.dart';
import 'package:really/screens/broker/others/home/payment_summary.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final TextEditingController priceController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Payment',
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookingSummaryCard(
              title: provider.serviceTitle,
              address: provider.serviceAddress,
              dateTime:
                  "${provider.serviceDate?.year}/${provider.serviceDate?.month}/${provider.serviceDate?.day} at ${provider.serviceTime?.hour}:${provider.serviceTime?.minute}",
              type: provider.freelancerType,
            ),
            SizedBox(height: 30),
            const Text(
              'Price',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              height: 55,
              decoration: BoxDecoration(
                border: Border.all(color: ReallyColors.deepBlue2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: const Text(
                      '\$',
                      style: TextStyle(
                        color: ReallyColors.deepBlue,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const VerticalDivider(
                      width: 1, thickness: 1, color: ReallyColors.deepBlue2),
                  Expanded(
                    child: TextField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                        border: InputBorder.none,
                        hintText: 'Enter price',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 50),
            ActionButton(
                title: "Continue",
                onPressed: () {
                  context.read<AppProvider>().servicePrice =
                      double.parse(priceController.text);
                  openNewScreen(context, PaymentSummaryScreen());
                })
          ],
        ),
      ),
    );
  }
}

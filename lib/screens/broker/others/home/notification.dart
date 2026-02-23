import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/screens/broker/others/settings/review.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text(
          "Notification",
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            children: [
              notificationCard(
                context,
                title: "Accepted",
                message: "Congrats! Your offer has been accepted.",
              ),
              notificationCard(context,
                  title: "Review",
                  message: "Check and approve the results", onTap: () {
                final bookingId = context.read<AppProvider>().bookingId;
                if (bookingId.isNotEmpty) {
                  openNewScreen(context, ReviewScreen(bookingId: bookingId));
                }
              }),
              notificationCard(
                context,
                title: "Accepted",
                message: "Congrats! Your offer has been accepted.",
              ),
              notificationCard(
                context,
                title: "Rejected",
                message: "Oops, you offer was rejected",
              ),
              notificationCard(
                context,
                title: "Accepted",
                message: "Congrats! Your offer has been accepted.",
              ),
              notificationCard(
                context,
                title: "Accepted",
                message: "Congrats! Your offer has been accepted.",
              ),
              notificationCard(
                context,
                title: "Accepted",
                message: "Congrats! Your offer has been accepted.",
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget notificationCard(
    BuildContext context, {
    required String title,
    required String message,
    VoidCallback? onTap,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 12,
                    color: ReallyColors.semiTransparent2,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 20),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:really/screens/broker/others/settings/review.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReallyColors.lightGray3,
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
                title: "Accepted",
                message: "Congrats! Your offer has been accepted.",
              ),
              notificationCard(
                  title: "Review",
                  message: "Check and approve the results",
                  onTap: () {
                    openNewScreen(context, ReviewScreen());
                  }),
              notificationCard(
                title: "Accepted",
                message: "Congrats! Your offer has been accepted.",
              ),
              notificationCard(
                title: "Rejected",
                message: "Oops, you offer was rejected",
              ),
              notificationCard(
                title: "Accepted",
                message: "Congrats! Your offer has been accepted.",
              ),
              notificationCard(
                title: "Accepted",
                message: "Congrats! Your offer has been accepted.",
              ),
              notificationCard(
                title: "Accepted",
                message: "Congrats! Your offer has been accepted.",
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget notificationCard({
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
              color: Colors.white,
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

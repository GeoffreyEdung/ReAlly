import 'package:flutter/material.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class JobPendingScreen extends StatefulWidget {
  const JobPendingScreen({super.key});

  @override
  State<JobPendingScreen> createState() => _JobPendingScreenState();
}

class _JobPendingScreenState extends State<JobPendingScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReallyColors.lightGray3,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          "Job details",
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
              margin: EdgeInsets.only(top: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Address',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 5),
                  Text(
                    '123 main st',
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  SizedBox(height: 40),
                  Text(
                    'Date and time',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'April 22, 2025 at 11:00 Am',
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  SizedBox(height: 40),
                  Text(
                    'Notes',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Capture the back and front, go inside and capture all the rooms',
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  SizedBox(height: 40),
                  Text(
                    'Offer',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '\$200',
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                ],
              ),
            ),
            SizedBox(height: 50),
            Text(
              "A 10% fee will be charged if you accept this offer",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            SizedBox(height: 10),
            ActionButton(
                title: "Accept",
                onPressed: () {
                  showSuccessDialog(
                      context: context,
                      successMessage:
                          "You have successfully accepted this offer",
                      onTap: () {
                        openSignWranglerBottomTabsScreen(context);
                      });
                }),
            SizedBox(height: 10),
            ActionButton(
                title: "Reject",
                buttonColor: Colors.transparent,
                buttonTextColor: ReallyColors.deepBlue,
                onPressed: () {
                  showSuccessDialog(
                      context: context,
                      successMessage:
                          "You have successfully rejected this offer",
                      onTap: () {
                        openSignWranglerBottomTabsScreen(context);
                      });
                })
          ],
        ),
      ),
    );
  }
}

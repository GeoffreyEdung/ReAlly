import 'package:flutter/material.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/screens/sign_wrangler/others/home/upload_image.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:provider/provider.dart';
import 'package:really/utils/app_provider.dart';

class JobInProgressScreen extends StatefulWidget {
  const JobInProgressScreen({super.key});

  @override
  State<JobInProgressScreen> createState() => _JobInProgressScreenState();
}

class _JobInProgressScreenState extends State<JobInProgressScreen> {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              margin: EdgeInsets.only(top: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    '123 Main St',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'April 22, 2025 at 11:00 AM',
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  SizedBox(height: 30),
                  Text(
                    'Notes',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Capture the back and front',
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  SizedBox(height: 30),
                  Text(
                    'Offer',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '\$200',
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Project picked up?",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Switch(
                  value: provider.jobPickedUp,
                  activeThumbColor: ReallyColors.deepBlue,
                  onChanged: (value) {
                    context.read<AppProvider>().toggleJobPickedUp(value);
                  },
                ),
              ],
            ),
            SizedBox(height: 40),
            ActionButton(
              title: "Continue",
              onPressed: () {
                openNewScreen(context, UploadImageScreen());
              },
            )
          ],
        ),
      ),
    );
  }
}

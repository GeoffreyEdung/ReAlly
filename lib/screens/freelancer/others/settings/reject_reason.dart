import 'package:flutter/material.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/screens/freelancer/others/home/upload_image.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class RejectReasonScreen extends StatelessWidget {
  const RejectReasonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TextEditingController reasonController = TextEditingController();

    return Scaffold(
      backgroundColor: ReallyColors.lightGray3,
      appBar: AppBar(
        title: const Text(
          'Reject reason',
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
            Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Reason for rejection',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "You didn't capture the back of the building, pls recapture and upload the pictures",
                      style: TextStyle(color: ReallyColors.semiTransparent2),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 60),
            ActionButton(title: "Resubmit", onPressed: () {
              openNewScreen(context, UploadImageScreen());
            })
          ],
        ),
      ),
    );
  }
}

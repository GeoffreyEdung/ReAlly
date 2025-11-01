import 'package:flutter/material.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/screens/sign_wrangler/others/home/image_preview.dart';
import 'package:really/screens/sign_wrangler/others/settings/reject_reason.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/components/primary/action_button.dart';

class JobSummaryScreen extends StatelessWidget {
  const JobSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReallyColors.lightGray3,
      appBar: AppBar(
        title: const Text(
          'Review',
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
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
                      '123 Main St',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'April 22, 2025 at 11:00 AM',
                      style: TextStyle(color: ReallyColors.semiTransparent2),
                    ),
                    SizedBox(height: 30),
                    Text(
                      'Notes',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Capture the back and front',
                      style: TextStyle(color: ReallyColors.semiTransparent2),
                    ),
                    SizedBox(height: 30),
                    Text(
                      'Offer',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '\$200',
                      style: TextStyle(color: ReallyColors.semiTransparent2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              const Text(
                'Images',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: GestureDetector(
                        onTap: () => openNewScreen(
                          context,
                          ImagePreviewScreen(imagePath: Images.house),
                        ),
                        child: Image.asset(
                          Images.house,
                          width: 100,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: GestureDetector(
                        onTap: () => openNewScreen(
                          context,
                          ImagePreviewScreen(imagePath: Images.house),
                        ),
                        child: Image.asset(
                          Images.house,
                          width: 100,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: GestureDetector(
                        onTap: () => openNewScreen(
                          context,
                          ImagePreviewScreen(imagePath: Images.house),
                        ),
                        child: Image.asset(
                          Images.house,
                          width: 100,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              ActionButton(
                title: "Submit",
                onPressed: () {
                  showSuccessDialog(
                      context: context,
                      successMessage:
                          "Your submissions are under review and will be approved by the agent",
                      onTap: () {
                        openSignWranglerBottomTabsScreen(context);
                      });
                },
              ),
              const SizedBox(height: 10),
              ActionButton(
                title: "Reject",
                buttonColor: Colors.transparent,
                buttonTextColor: ReallyColors.deepBlue,
                onPressed: () {
                  openNewScreen(context, RejectReasonScreen());
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

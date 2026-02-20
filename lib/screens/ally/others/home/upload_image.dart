import 'package:flutter/material.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class UploadImageScreen extends StatefulWidget {
  const UploadImageScreen({super.key});

  @override
  State<UploadImageScreen> createState() => _UploadImageScreenState();
}

class _UploadImageScreenState extends State<UploadImageScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          "Upload image",
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              height: 200,
              padding: const EdgeInsets.all(20),
              margin: EdgeInsets.only(top: 20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  InkWell(
                    onTap: () {},
                    child: Text(
                      'Click here to upload pictures from your device',
                      style: TextStyle(
                          color: ReallyColors.deepBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 40),
            ActionButton(
                title: "Upload images",
                onPressed: () {
                  showSuccessDialog(
                      context: context,
                      successMessage:
                          "Your submissions are under review and will be approved by the agent",
                      onTap: () {
                        openAllyBottomTabsScreen(context);
                      });
                })
          ],
        ),
      ),
    );
  }
}

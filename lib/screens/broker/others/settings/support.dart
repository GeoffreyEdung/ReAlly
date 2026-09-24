import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactSupportScreen extends StatelessWidget {
  const ContactSupportScreen({super.key});

  Future<void> _launchEmail() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'Support@yourreally.com',
      queryParameters: {'subject': 'Support Request'},
    );

    if (await canLaunchUrl(emailUri)) {
      await launchUrl(
        emailUri,
        mode: LaunchMode.externalApplication,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Support", style: TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Hi, let's help you today.",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  "The customer support team will respond in 2-3\nbusiness days.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12, color: ReallyColors.semiTransparent2),
                ),
                const SizedBox(height: 60),
                const Text(
                  "Send an email here",
                  style: TextStyle(
                      fontSize: 12, color: ReallyColors.semiTransparent2),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _launchEmail,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.email, color: ReallyColors.deepBlue),
                      const SizedBox(width: 6),
                      Text(
                        "Support@yourreally.com",
                        style: TextStyle(
                          color: ReallyColors.deepBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

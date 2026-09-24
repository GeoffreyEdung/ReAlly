import 'package:flutter/material.dart';
import 'package:really/components/layout/desktop_container.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:url_launcher/url_launcher.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DesktopContainer(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Privacy Policy'),
          elevation: 0,
        ),
        body: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Privacy Policy',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Our Privacy Policy outlines how we collect, use, and protect your data at ReAlly. To ensure you are reading the most up-to-date version, please view the policy on our official website.',
                style: TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 30),
              ActionButton(
                title: 'Read Privacy Policy',
                onPressed: () async {
                  final url = Uri.parse('https://yourreally.info/privacy.html');
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

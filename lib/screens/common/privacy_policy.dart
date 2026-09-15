import 'package:flutter/material.dart';
import 'package:really/components/layout/desktop_container.dart';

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
        body: const SingleChildScrollView(
          padding: EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Privacy Policy for ReAlly', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              Text('Last updated: September 2026', style: TextStyle(color: Colors.grey)),
              SizedBox(height: 20),
              Text('1. Information Collection', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('We collect necessary information to facilitate real estate services, including identity verification data, location data for dispatching, and payment information.'),
              SizedBox(height: 16),
              Text('2. How We Use Your Data', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('Your data is used strictly for connecting brokers with service providers (Allies and Sign Wranglers), processing payments securely via Stripe, and maintaining platform safety.'),
              SizedBox(height: 16),
              Text('3. Data Security', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('We implement strict security measures to protect your personal information. Payment details are never stored on our servers and are handled entirely by Stripe.'),
              SizedBox(height: 16),
              Text('4. Third-Party Sharing', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('We do not sell your personal data to third parties. Data is only shared with platform partners (e.g., Stripe, Google Maps) as strictly necessary to perform core app functions.'),
              SizedBox(height: 30),
              Text('By using ReAlly, you consent to this Privacy Policy.', style: TextStyle(fontStyle: FontStyle.italic)),
            ],
          ),
        ),
      ),
    );
  }
}

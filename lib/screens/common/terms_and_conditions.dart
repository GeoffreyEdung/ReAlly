import 'package:flutter/material.dart';
import 'package:really/components/layout/desktop_container.dart';

class TermsAndConditionsScreen extends StatelessWidget {
  const TermsAndConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DesktopContainer(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Terms & Conditions'),
          elevation: 0,
        ),
        body: const SingleChildScrollView(
          padding: EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Terms and Conditions', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              Text('Last updated: September 2026', style: TextStyle(color: Colors.grey)),
              SizedBox(height: 20),
              Text('1. Acceptance of Terms', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('By accessing or using ReAlly, you agree to be bound by these Terms and Conditions. If you disagree with any part of the terms, you may not access the service.'),
              SizedBox(height: 16),
              Text('2. User Responsibilities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('You are responsible for maintaining the confidentiality of your account credentials. You must provide accurate and up-to-date information, including valid professional licenses or vehicle insurance where applicable.'),
              SizedBox(height: 16),
              Text('3. Payments and Fees', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('All payments are processed securely via Stripe. Brokers agree to pay the listed fees for services booked. Service providers agree to ReAlly\'s platform fees which are automatically deducted from payouts.'),
              SizedBox(height: 16),
              Text('4. Prohibited Conduct', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('Users may not use ReAlly to coordinate payments outside of the platform. Doing so violates our Terms of Service and will result in immediate account suspension and loss of Payment Protection.'),
              SizedBox(height: 16),
              Text('5. Limitation of Liability', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('ReAlly acts only as a platform connecting brokers and service providers. We are not liable for any disputes, damages, or losses arising from interactions between users.'),
              SizedBox(height: 30),
              Text('For support, contact support@yourreally.info', style: TextStyle(fontStyle: FontStyle.italic)),
            ],
          ),
        ),
      ),
    );
  }
}

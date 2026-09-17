import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';


/// Shown to Allies and Sign Wranglers immediately after they complete
/// onboarding (profile + compliance). They land here and cannot access
/// the platform until an Admin approves their account in the Admin portal.
class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Icon
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: ReallyColors.deepBlue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: ReallyColors.deepBlue,
                  size: 52,
                ),
              ),
              const SizedBox(height: 28),

              // Title
              const Text(
                "Application Under Review",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // Body text
              const Text(
                "Thank you for applying to join ReAlly! Your profile and documents have been submitted and are currently being reviewed by our team.\n\nYou will receive a push notification as soon as your account is approved.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 48),

              // Sign out button
              TextButton.icon(
                onPressed: () => FirebaseAuth.instance.signOut(),
                icon: const Icon(Icons.logout, size: 18, color: Colors.red),
                label: const Text(
                  "Sign Out",
                  style: TextStyle(color: Colors.red, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

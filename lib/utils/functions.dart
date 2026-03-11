import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:really/screens/broker/bottom%20tabs/broker_buttom_tabs.dart';
import 'package:really/screens/onboarding/splash_screen.dart';
import 'package:really/screens/ally/bottom%20tabs/ally_buttom_tabs.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/sign_wrangler_buttom_tabs.dart';
import 'package:really/components/primary/message_dialog.dart';
import 'package:really/utils/really_colors.dart';

openNewScreen(BuildContext context, Widget screenName) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => screenName),
  );
}

void openNewwScreen(BuildContext context, Widget screenName) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => screenName),
    (Route<dynamic> route) => false,
  );
}

void openBrokerBottomTabsScreen(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => BrokerBottomTabsScreen()),
    (Route<dynamic> route) => false,
  );
}

void openAllyBottomTabsScreen(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => AllyBottomTabsScreen()),
    (Route<dynamic> route) => false,
  );
}

void openSignWranglerBottomTabsScreen(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => SignWranglerBottomTabsScreen()),
    (Route<dynamic> route) => false,
  );
}

Future<void> showSignOutDialog(
  BuildContext context,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.logout, color: Colors.red, size: 32),
              ),
              const SizedBox(height: 16),
              const Text(
                "Sign Out",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                "Are you sure you want to sign out?",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text("Cancel"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text("Sign Out",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  if (confirmed == true) {
    if (!context.mounted) return;
    signOutUser(context);
  }
}

void signOutUser(BuildContext context) async {
  await FirebaseAuth.instance.signOut();
  if (!context.mounted) return;
  openNewwScreen(context, SplashScreen());
}

Future<void> sendNotification({
  required String userId,
  required String title,
  required String message,
  String? type,
  String? bookingId,
}) async {
  await FirebaseFirestore.instance.collection('notifications').add({
    'userId': userId,
    'title': title,
    'message': message,
    'type': type ?? 'info',
    'bookingId': bookingId,
    'createdAt': FieldValue.serverTimestamp(),
    'read': false,
  });
}

double toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

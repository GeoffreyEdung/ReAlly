import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:really/screens/broker/bottom%20tabs/broker_buttom_tabs.dart';
import 'package:really/screens/onboarding/splash_screen.dart';
import 'package:really/screens/ally/bottom%20tabs/ally_buttom_tabs.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/sign_wrangler_buttom_tabs.dart';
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
      return AlertDialog(
        backgroundColor: ReallyColors.lightGray4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          "Sign Out",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          "Are you sure you want to sign out?",
          style: TextStyle(
              fontSize: 14,
              color: ReallyColors.semiTransparent2,
              fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("No"),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text("Yes", style: TextStyle(color: Colors.red)),
          ),
        ],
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

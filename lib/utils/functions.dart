import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:really/screens/broker/bottom%20tabs/broker_buttom_tabs.dart';
import 'package:really/screens/onboarding/splash_screen.dart';
import 'package:really/screens/ally/bottom%20tabs/ally_buttom_tabs.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/sign_wrangler_buttom_tabs.dart';
// import 'package:really/screens/ad_rep/bottom%20tabs/ad_rep_bottom_tabs.dart';
import 'package:really/components/primary/message_dialog.dart';
import 'package:really/components/layout/desktop_container.dart';

openNewScreen(BuildContext context, Widget screenName) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => DesktopContainer(child: screenName)),
  );
}

void openNewScreenWithClearStack(BuildContext context, Widget screenName) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => DesktopContainer(child: screenName)),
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

// void openAdRepBottomTabsScreen(BuildContext context) {
//   Navigator.pushAndRemoveUntil(
//     context,
//     MaterialPageRoute(builder: (_) => const AdRepBottomTabsScreen()),
//     (Route<dynamic> route) => false,
//   );
// }

Future<void> showSignOutDialog(BuildContext context) async {
  final confirmed = await showMessageDialog(
    context: context,
    title: "Sign Out",
    message: "Are you sure you want to sign out?",
    isConfirmation: true,
    buttonText: "Sign Out",
  );

  if (confirmed == true) {
    if (!context.mounted) return;
    signOutUser(context);
  }
}

void signOutUser(BuildContext context) async {
  await FirebaseAuth.instance.signOut();
  if (!context.mounted) return;
  openNewScreenWithClearStack(context, SplashScreen());
}

Future<void> sendNotification({
  required String userId,
  required String title,
  required String message,
  String? type,
  String? bookingId,
  String? collection,
}) async {
  await FirebaseFirestore.instance.collection('notifications').add(Sanitizer.sanitizeMap({
    'userId': userId,
    'title': title,
    'body': message,
    'type': type ?? 'info',
    'relatedId': bookingId,
    if (collection != null) 'collection': collection,
    'createdAt': FieldValue.serverTimestamp(),
    'isRead': false,
  }));
}

Future<void> removeJobNotifications(String bookingId) async {
  final querySnapshot = await FirebaseFirestore.instance
      .collection('notifications')
      .where('relatedId', isEqualTo: bookingId)
      .where('type', whereIn: ['new_sign_job', 'job_request'])
      .get();
  for (var doc in querySnapshot.docs) {
    await doc.reference.delete();
  }
}

double toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

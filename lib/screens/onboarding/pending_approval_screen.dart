import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/components/layout/desktop_container.dart';
import 'package:really/screens/ally/bottom tabs/ally_buttom_tabs.dart';
import 'package:really/screens/onboarding/login.dart';
import 'package:really/screens/sign_wrangler/bottom tabs/sign_wrangler_buttom_tabs.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/really_colors.dart';

/// Shown to Allies and Sign Wranglers immediately after they complete
/// onboarding (profile + compliance). They land here and cannot access
/// the platform until an Admin approves their account in the Admin portal.
/// Automatically listens for approval in real-time and routes to Dashboard.
class PendingApprovalScreen extends StatefulWidget {
  const PendingApprovalScreen({super.key});

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  StreamSubscription<DocumentSnapshot>? _userSubscription;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _listenForApproval();
  }

  void _listenForApproval() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _userSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .listen((snapshot) {
      if (!mounted || _hasNavigated || !snapshot.exists) return;
      final data = snapshot.data();
      if (data == null) return;

      final bool isApproved = data['isApproved'] == true;
      if (isApproved) {
        _hasNavigated = true;
        final userType = fromString(data['userType']);
        final appProvider = context.read<AppProvider>();
        appProvider.setUserType(userType);
        final String name = (data['fullName'] ?? '').toString();
        if (name.isNotEmpty) appProvider.setUserName(name);

        EasyLoading.showSuccess("Your account is approved!\nWelcome to ReAlly.");

        if (userType == UserType.ally) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (_) => const DesktopContainer(child: AllyBottomTabsScreen())),
            (route) => false,
          );
        } else if (userType == UserType.signWrangler) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    const DesktopContainer(child: SignWranglerBottomTabsScreen())),
            (route) => false,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    super.dispose();
  }

  void _signOut() async {
    _userSubscription?.cancel();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const DesktopContainer(child: LoginScreen())),
      (route) => false,
    );
  }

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
                onPressed: _signOut,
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

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/settings_card.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/screens/sign_wrangler/others/settings/profile.dart';
import 'package:really/screens/sign_wrangler/others/settings/support.dart';
import 'package:really/utils/functions.dart';
import 'package:really/screens/common/others/delete_account.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  final _uid = FirebaseAuth.instance.currentUser?.uid;
  bool _isLoadingConnect = true;
  bool _isSetupComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkConnectStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Called every time the app comes back to the foreground.
  /// If the user previously tapped Payout Settings (opening Safari for
  /// Stripe Express onboarding), we re-check their connect status so the
  /// badge updates to "Connected" without requiring a manual restart.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkConnectStatus();
    }
  }

  Future<void> _checkConnectStatus() async {
    try {
      final result = await FirebaseFunctions.instance.httpsCallable('checkConnectStatus').call();
      if (mounted) {
        setState(() {
          _isSetupComplete = result.data['isSetupComplete'] ?? false;
          _isLoadingConnect = false;
        });
      }
      
      if (_isSetupComplete && _uid != null) {
        FirebaseFirestore.instance.collection('users').doc(_uid).update({
          'stripeConnectSetupComplete': true,
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingConnect = false;
        });
      }
    }
  }

  Future<void> _handleConnectBank() async {
    EasyLoading.show(status: "Generating link...");
    try {
      final result = await FirebaseFunctions.instance.httpsCallable('createConnectOnboardingLink').call({});
      final String urlStr = result.data['url'];
      final Uri url = Uri.parse(urlStr);
      EasyLoading.dismiss();
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        EasyLoading.showError("Could not launch link");
      }
    } on FirebaseFunctionsException catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError(e.message ?? "Failed to get onboarding link");
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Failed to get onboarding link");
    }
  }


  Future<void> _toggleJobNotifications(bool enabled) async {
    if (_uid == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .update({'jobNotificationsEnabled': enabled});
          
      if (enabled) {
        await FirebaseMessaging.instance.subscribeToTopic('all_wranglers');
      } else {
        await FirebaseMessaging.instance.unsubscribeFromTopic('all_wranglers');
      }
    } catch (e) {
      EasyLoading.showError('Failed to update notification preference.');
    }
  }

  Future<void> _togglePushNotifications(bool enabled) async {
    if (_uid == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .update({'notificationsEnabled': enabled});
    } catch (e) {
      EasyLoading.showError('Failed to update notification preference.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Settings",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 60),
              SettingsCard(
                cardText: "Profile settings",
                icon: Icons.person_outline,
                onPressed: () {
                  openNewScreen(context, const SignWranglerProfileScreen());
                },
              ),
              SettingsCard(
                cardText: "Support",
                icon: Icons.help_outline,
                onPressed: () {
                  openNewScreen(context, const ContactSupportScreen());
                },
              ),

              // ── Job Notification Toggle ──────────────────────────────────
              if (_uid != null)
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(_uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    final bool jobNotifEnabled =
                        (snapshot.data?.data() as Map<String, dynamic>?)?[
                                'jobNotificationsEnabled'] ??
                            true;
                    final bool pushNotifEnabled =
                        (snapshot.data?.data() as Map<String, dynamic>?)?[
                                'notificationsEnabled'] ??
                            true;
                    return Column(
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.07),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.notifications_active_outlined,
                                color: pushNotifEnabled
                                    ? Colors.green
                                    : Colors.grey,
                                size: 22,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Push Notifications',
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500),
                                    ),
                                    Text(
                                      pushNotifEnabled
                                          ? 'You\'ll be notified of new messages and updates'
                                          : 'Notifications are muted',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: pushNotifEnabled,
                                activeThumbColor: Colors.green,
                                activeTrackColor: Colors.green.withValues(alpha: 0.4),
                                onChanged: _togglePushNotifications,
                              ),
                            ],
                          ),
                        ),
                        Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.07),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.notifications_active_outlined,
                            color: jobNotifEnabled
                                ? Colors.green
                                : Colors.grey,
                            size: 22,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'New Job Alerts',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500),
                                ),
                                Text(
                                  jobNotifEnabled
                                      ? 'You\'ll be notified when new sign jobs are posted'
                                      : 'You won\'t receive new job alerts',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: jobNotifEnabled,
                            activeThumbColor: Colors.green,
                            activeTrackColor: Colors.green.withValues(alpha: 0.4),
                            onChanged: _toggleJobNotifications,
                          ),
                         ],
                        ),
                        ),  // end Job Alerts Container
                      ],     // end Column children
                    );       // end Column
                  },
              ),
              // ────────────────────────────────────────────────────────────

              StreamBuilder<DocumentSnapshot>(
                stream: _uid != null
                    ? FirebaseFirestore.instance.collection('users').doc(_uid).snapshots()
                    : const Stream.empty(),
                builder: (context, snapshot) {
                  bool isSetupComplete = _isSetupComplete;
                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>;
                    if (data['stripeConnectSetupComplete'] == true) {
                      isSetupComplete = true;
                    }
                  }
                  
                  return SettingsCard(
                    cardText: "Payout Settings",
                    icon: Icons.account_balance,
                    onPressed: _handleConnectBank,
                    trailing: _isLoadingConnect 
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isSetupComplete ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isSetupComplete ? "Connected" : "Setup Required",
                            style: TextStyle(
                              fontSize: 12,
                              color: isSetupComplete ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                  );
                },
              ),
              SettingsCard(
                cardText: "Dark Mode",
                icon: Icons.dark_mode_outlined,
                onPressed: () {},
                trailing: DropdownButton<ThemeMode>(
                  value: context.watch<AppProvider>().themeMode,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(
                      value: ThemeMode.system,
                      child: Text("System", style: TextStyle(fontSize: 14)),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.light,
                      child: Text("Light", style: TextStyle(fontSize: 14)),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.dark,
                      child: Text("Dark", style: TextStyle(fontSize: 14)),
                    ),
                  ],
                  onChanged: (mode) {
                    if (mode != null) {
                      context.read<AppProvider>().setThemeMode(mode);
                    }
                  },
                ),
              ),
              SettingsCard(
                cardText: "Privacy Policy",
                icon: Icons.privacy_tip_outlined,
                onPressed: () async {
                  final url = Uri.parse('https://yourreally.info/privacy.html');
                  if (await canLaunchUrl(url)) await launchUrl(url);
                },
                trailing: const Icon(Icons.open_in_new, size: 18, color: Colors.grey),
              ),
              SettingsCard(
                cardText: "Terms & Conditions",
                icon: Icons.gavel_outlined,
                onPressed: () async {
                  final url = Uri.parse('https://yourreally.info/terms.html');
                  if (await canLaunchUrl(url)) await launchUrl(url);
                },
                trailing: const Icon(Icons.open_in_new, size: 18, color: Colors.grey),
              ),
              SettingsCard(
                cardText: "Delete Account",
                icon: Icons.delete_forever_outlined,
                onPressed: () {
                  openNewScreen(context, const DeleteAccountScreen());
                },
                textColor: Colors.grey,
              ),
              SettingsCard(
                cardText: "Sign out",
                icon: Icons.logout,
                onPressed: () => showSignOutDialog(context),
                textColor: Colors.red,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/settings_card.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/screens/broker/others/settings/profile.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:really/screens/broker/others/settings/support.dart';
import 'package:really/screens/broker/others/settings/inventory.dart';
import 'package:really/screens/broker/others/settings/payment_methods.dart';
import 'package:really/utils/functions.dart';
import 'package:really/screens/common/others/delete_account.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _uid = FirebaseAuth.instance.currentUser?.uid;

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
              SizedBox(height: 20),
              
              if (_uid != null)
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(_uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    final bool notifEnabled =
                        (snapshot.data?.data() as Map<String, dynamic>?)?[
                                'notificationsEnabled'] ??
                            true;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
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
                            color: notifEnabled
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
                                  notifEnabled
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
                            value: notifEnabled,
                            activeThumbColor: Colors.green,
                            activeTrackColor: Colors.green.withValues(alpha: 0.4),
                            onChanged: _togglePushNotifications,
                          ),
                        ],
                      ),
                    );
                  },
                ),

              SettingsCard(
                cardText: "Profile settings",
                icon: Icons.person_outline,
                onPressed: () {
                  openNewScreen(context, const AgentsProfileScreen());
                },
              ),
              SettingsCard(
                cardText: "My Inventory",
                icon: Icons.inventory_2_outlined,
                onPressed: () {
                  openNewScreen(context, const InventoryScreen());
                },
              ),
              SettingsCard(
                cardText: "Payment Methods",
                icon: Icons.credit_card_outlined,
                onPressed: () {
                  openNewScreen(context, const PaymentMethodsScreen());
                },
              ),
              SettingsCard(
                cardText: "Support",
                icon: Icons.help_outline,
                onPressed: () {
                  openNewScreen(context, const ContactSupportScreen());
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
                onPressed: () {
                  showSignOutDialog(context);
                },
                textColor: Colors.red,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:really/components/primary/settings_card.dart';
import 'package:really/screens/broker/others/settings/payment_info.dart';
import 'package:really/screens/broker/others/settings/profile.dart';
import 'package:really/screens/broker/others/settings/support.dart';
import 'package:really/screens/broker/others/settings/inventory.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Settings",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 60),
              SettingsCard(
                cardText: "Profile settings",
                icon: Images.profile,
                onPressed: () {
                  openNewScreen(context, const AgentsProfileScreen());
                },
              ),
              SettingsCard(
                cardText: "My Inventory",
                icon: Images.bookings,
                onPressed: () {
                  openNewScreen(context, const InventoryScreen());
                },
              ),
              SettingsCard(
                cardText: "Payment Info",
                icon: Images.paymentInfo,
                onPressed: () {
                  openNewScreen(context, const PaymentInfoScreen());
                },
              ),
              SettingsCard(
                cardText: "Support",
                icon: Images.support,
                onPressed: () {
                  openNewScreen(context, const ContactSupportScreen());
                },
              ),
              SettingsCard(
                cardText: "Sign out",
                icon: Images.signOut,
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

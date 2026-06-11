import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/settings_card.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/screens/broker/others/settings/profile.dart';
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

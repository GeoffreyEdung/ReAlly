import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/utils/pricing_calculator.dart';
import 'package:really/utils/sanitizer.dart';

class FeeSettingsScreen extends StatefulWidget {
  const FeeSettingsScreen({super.key});

  @override
  State<FeeSettingsScreen> createState() => _FeeSettingsScreenState();
}

class _FeeSettingsScreenState extends State<FeeSettingsScreen> {
  final TextEditingController standardFeeController = TextEditingController();
  final TextEditingController myAllyFeeController = TextEditingController();
  final TextEditingController signServiceChargeController =
      TextEditingController();
  final TextEditingController photographerBonusController =
      TextEditingController();
  final TextEditingController wranglerInstallController =
      TextEditingController();
  final TextEditingController wranglerPickupController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCurrentSettings();
  }

  void _loadCurrentSettings() {
    // PricingCalculator should already be initialized in main.dart
    standardFeeController.text =
        (PricingCalculator.standardFeePercentage * 100).toStringAsFixed(0);
    myAllyFeeController.text =
        (PricingCalculator.myAllyFeePercentage * 100).toStringAsFixed(0);
    signServiceChargeController.text =
        PricingCalculator.signServiceCharge.toStringAsFixed(2);
    photographerBonusController.text =
        PricingCalculator.photographerSignBonus.toStringAsFixed(2);
    wranglerInstallController.text =
        PricingCalculator.wranglerInstallPayout.toStringAsFixed(2);
    wranglerPickupController.text =
        PricingCalculator.wranglerPickupPayout.toStringAsFixed(2);
  }

  Future<void> _saveSettings() async {
    EasyLoading.show(status: "Saving config...");

    try {
      final standardFee =
          (double.tryParse(standardFeeController.text) ?? 20.0) / 100;
      final myAllyFee =
          (double.tryParse(myAllyFeeController.text) ?? 10.0) / 100;
      final signServiceCharge =
          double.tryParse(signServiceChargeController.text) ?? 49.00;
      final photographerBonus =
          double.tryParse(photographerBonusController.text) ?? 15.00;
      final wranglerInstall =
          double.tryParse(wranglerInstallController.text) ?? 20.00;
      final wranglerPickup =
          double.tryParse(wranglerPickupController.text) ?? 20.00;

      await FirebaseFirestore.instance
          .collection('settings')
          .doc('pricing')
          .set(Sanitizer.sanitizeMap({
        'standardFeePercentage': standardFee,
        'myAllyFeePercentage': myAllyFee,
        'signServiceCharge': signServiceCharge,
        'photographerSignBonus': photographerBonus,
        'wranglerInstallPayout': wranglerInstall,
        'wranglerPickupPayout': wranglerPickup,
      }));

      // Update in-memory calculator values immediately
      PricingCalculator.standardFeePercentage = standardFee;
      PricingCalculator.myAllyFeePercentage = myAllyFee;
      PricingCalculator.signServiceCharge = signServiceCharge;
      PricingCalculator.photographerSignBonus = photographerBonus;
      PricingCalculator.wranglerInstallPayout = wranglerInstall;
      PricingCalculator.wranglerPickupPayout = wranglerPickup;

      EasyLoading.dismiss();

      if (mounted) {
        showSuccessDialog(
          context: context,
          successMessage: "Fee settings updated successfully.",
          onTap: () {
            Navigator.pop(context); // Close dialog
            Navigator.pop(context); // Go back to admin home
          },
        );
      }
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Failed to save settings. Please try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Fee Setting & Payout Audit",
            style: TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Platform Fee Percentages",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                "Enter percentages as whole numbers (e.g. 20 for 20%).",
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13),
              ),
              const SizedBox(height: 20),
              InputField(
                fieldName: "Standard Broker Fee (%)",
                controller: standardFeeController,
                hintText: "20",
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 15),
              InputField(
                fieldName: '"My Ally" Discount Fee (%)',
                controller: myAllyFeeController,
                hintText: "10",
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 40),
              const Text(
                "Sign Service Flat Charges",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                "Enter amounts in USD without the dollar sign.",
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13),
              ),
              const SizedBox(height: 20),
              InputField(
                fieldName: "Broker Charge for Sign Service (\$)",
                controller: signServiceChargeController,
                hintText: "49.00",
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 15),
              InputField(
                fieldName: "Photographer Admin Bonus (\$)",
                controller: photographerBonusController,
                hintText: "15.00",
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 40),
              const Text(
                "Sign Wrangler Payouts",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              InputField(
                fieldName: "Wrangler Install Payout (\$)",
                controller: wranglerInstallController,
                hintText: "20.00",
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 15),
              InputField(
                fieldName: "Wrangler Pickup Payout (\$)",
                controller: wranglerPickupController,
                hintText: "20.00",
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 50),
              ActionButton(
                title: "Save Config",
                onPressed: _saveSettings,
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    standardFeeController.dispose();
    myAllyFeeController.dispose();
    signServiceChargeController.dispose();
    photographerBonusController.dispose();
    wranglerInstallController.dispose();
    wranglerPickupController.dispose();
    super.dispose();
  }
}

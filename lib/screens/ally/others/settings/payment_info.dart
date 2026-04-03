import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field2.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/text_validator.dart';
import 'package:really/utils/sanitizer.dart';

class PaymentInfoScreen extends StatefulWidget {
  const PaymentInfoScreen({super.key});

  @override
  State<PaymentInfoScreen> createState() => _PaymentInfoScreenState();
}

class _PaymentInfoScreenState extends State<PaymentInfoScreen> {
  final TextEditingController accountNameController = TextEditingController();
  final TextEditingController accountNumberController = TextEditingController();
  final TextEditingController bankNameController = TextEditingController();
  final TextEditingController routingNumberController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Payment info", style: TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_balance,
                      size: 30, color: ReallyColors.deepBlue),
                  const SizedBox(width: 8),
                  const Text(
                    "Add Bank Details",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              InputField2(
                  label: "Account Holder Name",
                  controller: accountNameController),
              const SizedBox(height: 20),
              InputField2(label: "Bank Name", controller: bankNameController),
              const SizedBox(height: 20),
              InputField2(
                  label: "Account Number", controller: accountNumberController),
              const SizedBox(height: 20),
              InputField2(
                  label: "Routing Number", controller: routingNumberController),
              const SizedBox(height: 50),
              ActionButton(
                  title: "Add Bank",
                  onPressed: () {
                    addBankDetails();
                  })
            ],
          ),
        ),
      ),
    );
  }

  void addBankDetails() async {
    if (isInValid(accountNameController) ||
        isInValid(accountNumberController) ||
        isInValid(bankNameController) ||
        isInValid(routingNumberController)) {
      EasyLoading.showError("Please complete all fields");
      return;
    }

    EasyLoading.show();

    try {
      final String? uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        EasyLoading.showError("User not logged in");
        return;
      }

      await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .collection("bank_details")
          .add(Sanitizer.sanitizeMap({
        "accountName": accountNameController.text,
        "accountNumber": accountNumberController.text,
        "bankName": bankNameController.text,
        "routingNumber": routingNumberController.text,
        "createdAt": FieldValue.serverTimestamp(),
      }));

      EasyLoading.showSuccess("Bank details added successfully");
      if (mounted) Navigator.pop(context);
    } catch (e) {
      EasyLoading.showError("Error saving bank details");
    }
  }
}

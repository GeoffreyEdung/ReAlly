import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field2.dart';
import 'package:really/utils/text_validator.dart';

class PaymentInfoScreen extends StatefulWidget {
  const PaymentInfoScreen({super.key});

  @override
  State<PaymentInfoScreen> createState() => _PaymentInfoScreenState();
}

class _PaymentInfoScreenState extends State<PaymentInfoScreen> {
  FirebaseFirestore firestore = FirebaseFirestore.instance;

  final TextEditingController cardNumberController = TextEditingController();
  final TextEditingController expiryController = TextEditingController();
  final TextEditingController cvvController = TextEditingController();
  final TextEditingController nameController = TextEditingController();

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
                children: const [
                  Icon(Icons.credit_card, size: 30),
                  SizedBox(width: 5),
                  Text(
                    "Add Card",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 30),
              InputField2(label: "Cardholder Name", controller: nameController),
              SizedBox(height: 20),
              InputField2(
                  label: "Card Number", controller: cardNumberController),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                      child: InputField2(
                          label: "MM/YY", controller: expiryController)),
                  SizedBox(width: 20),
                  Expanded(
                    child: InputField2(label: "Cvv", controller: cvvController),
                  ),
                ],
              ),
              const SizedBox(height: 50),
              ActionButton(
                  title: "Save card",
                  onPressed: () {
                    addCard();
                  })
            ],
          ),
        ),
      ),
    );
  }

  void addCard() async {
    if (isInValid(nameController) ||
        isInValid(cardNumberController) ||
        isInValid(expiryController) ||
        isInValid(cvvController)) {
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

      await firestore
          .collection("users")
          .doc(uid)
          .collection("payment_cards")
          .add({
        "cardHolderName": nameController.text,
        "cardNumber": cardNumberController
            .text, // Note: In production, use Stripe for real PCI compliance
        "expiry": expiryController.text,
        "cvv": cvvController.text,
        "createdAt": FieldValue.serverTimestamp(),
      });

      EasyLoading.showSuccess("Card added successfully");
      if (mounted) Navigator.pop(context);
    } catch (e) {
      EasyLoading.showError("Error saving card");
    }
  }
}

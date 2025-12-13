import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/auth_options.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/components/constants/compliance_agreements.dart';
import 'package:really/screens/onboarding/compliance_screen.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/text_validator.dart';

class SignupScreen extends StatelessWidget {
  SignupScreen({super.key});

  FirebaseAuth auth = FirebaseAuth.instance;
  FirebaseFirestore firestore = FirebaseFirestore.instance;

  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Create Account",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Create an account with us",
                    style: TextStyle(
                        fontSize: 14, color: ReallyColors.semiTransparent2),
                  ),
                  const SizedBox(height: 25),
                  InputField(
                    controller: fullNameController,
                    hintText: "Enter your full name",
                    fieldName: 'Full Name',
                  ),
                  InputField(
                    controller: emailController,
                    hintText: "Type your email address",
                    fieldName: 'Email',
                  ),
                  InputField(
                    controller: passwordController,
                    hintText: "Enter your Password",
                    obscureText: true,
                    fieldName: 'Password',
                  ),
                  InputField(
                    controller: confirmPasswordController,
                    hintText: "Confirm your Password",
                    obscureText: true,
                    fieldName: 'Confirm Password',
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: ActionButton(
                      title: "Continue",
                      onPressed: () {
                        signUp(context);
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            children: [
                              const TextSpan(
                                text:
                                    "Creating an account on really means you have agreed to\nour ",
                                style: TextStyle(
                                  color: ReallyColors.semiTransparent2,
                                  fontSize: 12,
                                ),
                              ),
                              TextSpan(
                                text: "Privacy Policy.",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: ReallyColors.deepBlue,
                                  fontSize: 12,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () {
                                    // Placeholder for privacy policy navigation
                                  },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 50),
                  const Row(
                    children: [
                      Expanded(child: Divider(color: Colors.grey)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8.0),
                        child: Text(
                          "Or Login With",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(child: Divider(color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 50),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(width: 20),
                      AuthOptionsBox(
                        image: Images.google,
                        boxText: 'Google',
                        onTap: () {
                          // Placeholder for Google login
                        },
                      ),
                      const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void signUp(BuildContext context) async {
    if (isInValid(fullNameController) ||
        isInValid(emailController) ||
        isInValid(passwordController) ||
        isInValid(confirmPasswordController)) {
      EasyLoading.showError("Please complete all fields");
      return;
    } else if (passwordController.text != confirmPasswordController.text) {
      EasyLoading.showError("Password and confirm password must match");
      return;
    }

    EasyLoading.show();

    try {
      await auth.createUserWithEmailAndPassword(
          email: emailController.text, password: passwordController.text);

      var userType = context.read<AppProvider>().userType;
      await firestore.collection("users").doc(auth.currentUser!.uid).set({
        "fullName": fullNameController.text,
        "status": "Active",
        "email": emailController.text,
        "userType": userType.name,
        "complianceAccepted": false,
      });
      EasyLoading.dismiss();

      // Navigate to appropriate compliance screen based on user type
      if (!context.mounted) return;

      String agreementText;
      bool requiresDocuments = false;

      if (userType == UserType.broker) {
        agreementText = ComplianceAgreements.brokerAgreement;
      } else if (userType == UserType.ally) {
        agreementText = ComplianceAgreements.allyAgreement;
      } else if (userType == UserType.signWrangler) {
        agreementText = ComplianceAgreements.signWranglerAgreement;
        requiresDocuments = true;
      } else {
        agreementText = '';
      }

      openNewScreen(
        context,
        ComplianceScreen(
          agreementText: agreementText,
          userType: userType,
          requiresDocuments: requiresDocuments,
        ),
      );
    } catch (e) {
      EasyLoading.showError("Unable to create user");
    }
  }
}

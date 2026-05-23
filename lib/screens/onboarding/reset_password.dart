import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/primary/message_dialog.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/text_validator.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  FirebaseAuth auth = FirebaseAuth.instance;

  TextEditingController emailController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          "Forgotten password",
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 50),
                  const Text(
                    "Input your registered email address to reset\nyour password",
                    style: TextStyle(
                        fontSize: 14, color: ReallyColors.semiTransparent2),
                  ),
                  const SizedBox(height: 25),
                  InputField(
                    controller: emailController,
                    hintText: "Type your email address",
                    fieldName: 'Email',
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Email is required";
                      } else if (!RegExp(r'^[^@]+@[^@]+\.[^@]+')
                          .hasMatch(value)) {
                        return "Please enter a valid email";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  ActionButton(
                    title: "Send email",
                    onPressed: () {
                      resetPassword();
                    },
                  ),
                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Didn't receive an email? ",
                        style: TextStyle(
                            fontSize: 12, color: ReallyColors.semiTransparent2),
                      ),
                      InkWell(
                        onTap: () {
                          resetPassword();
                        },
                        child: const Text(
                          'Resend',
                          style: TextStyle(
                              color: ReallyColors.deepBlue,
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void resetPassword() async {
    if (isInValid(emailController)) {
      EasyLoading.showError("Please input your email");
      return;
    }
    EasyLoading.show();
    try {
      await auth.sendPasswordResetEmail(email: emailController.text);
      EasyLoading.dismiss();
      if (!mounted) return;
      showMessageDialog(
        context: context,
        title: "Email Sent",
        message: "Please check your email for reset password instructions.",
      );
    } catch (e) {
      EasyLoading.showError("Failed to send reset email: $e");
    } finally {
      EasyLoading.dismiss();
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/auth_options.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/screens/onboarding/reset_password.dart';
import 'package:really/screens/onboarding/sign_up.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/text_validator.dart';

class LoginScreen extends StatelessWidget {
  LoginScreen({super.key});

  FirebaseAuth auth = FirebaseAuth.instance;
  FirebaseFirestore firestore = FirebaseFirestore.instance;

  final TextEditingController emailController =
      TextEditingController(text: "mn@gmail.com");
  final TextEditingController passwordController =
      TextEditingController(text: "12345678");

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "Login your Account",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Login in to view and search your images",
                      style: TextStyle(
                        fontSize: 14,
                        color: ReallyColors.semiTransparent2,
                      ),
                    ),
                    const SizedBox(height: 25),
                    InputField(
                      controller: emailController,
                      hintText: "Type your email address",
                      fieldName: 'Email',
                    ),
                    InputField(
                      controller: passwordController,
                      hintText: "Enter your password",
                      fieldName: 'Password',
                      obscureText: true,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Spacer(),
                        InkWell(
                          onTap: () {
                            openNewScreen(context, ResetPasswordScreen());
                          },
                          child: const Text(
                            "Forgot password?",
                            style: TextStyle(
                              color: ReallyColors.deepBlue,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: ActionButton(
                        title: "Continue",
                        onPressed: () {
                          login(context);
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Don't have an account? ",
                          style: TextStyle(fontSize: 12),
                        ),
                        InkWell(
                          onTap: () {
                            openNewScreen(context, SignupScreen());
                          },
                          child: const Text(
                            "Create account",
                            style: TextStyle(
                              color: ReallyColors.deepBlue,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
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
                        AuthOptionsBox(
                          image: Images.google,
                          boxText: 'Google',
                          onTap: () {
                            // placeholder
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void login(BuildContext context) async {
    EasyLoading.show();
    if (isInValid(emailController) || isInValid(passwordController)) {
      EasyLoading.showError("Please complete all fields");
      return;
    }

    try {
      await auth.signInWithEmailAndPassword(
          email: emailController.text, password: passwordController.text);

      var userInfo =
          (await firestore.collection("users").doc(auth.currentUser!.uid).get())
              .data();
      var userType = fromString(userInfo?['userType']);
      var userName = userInfo?["fullName"];
      EasyLoading.dismiss();

      context.read<AppProvider>().setUserType(userType);
      context.read<AppProvider>().setUserName(userName);

      if (userType == UserType.broker) {
        openBrokerBottomTabsScreen(context);
      } else if (userType == UserType.ally) {
        openAllyBottomTabsScreen(context);
      } else if (userType == UserType.signWrangler) {
        openSignWranglerBottomTabsScreen(context);
      }
    } catch (e) {
      EasyLoading.showError("Unable to login");
    }
  }
}

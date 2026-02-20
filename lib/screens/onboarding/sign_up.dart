import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/auth_options.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/screens/onboarding/email_verification_screen.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/text_validator.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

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
                  Text(
                    "Create an account with us",
                    style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                    keyboardType: TextInputType.emailAddress,
                  ),
                  InputField(
                    controller: passwordController,
                    hintText: "Enter your Password",
                    obscureText: _obscurePassword,
                    fieldName: 'Password',
                    suffixIcon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onSuffixIconPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  InputField(
                    controller: confirmPasswordController,
                    hintText: "Confirm your Password",
                    obscureText: _obscureConfirmPassword,
                    fieldName: 'Confirm Password',
                    suffixIcon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onSuffixIconPressed: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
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
                              TextSpan(
                                text:
                                    "Creating an account on really means you have agreed to\nour ",
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                              TextSpan(
                                text: "Privacy Policy.",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                  fontSize: 12,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () {},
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
                          "Or Sign Up With",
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
                          _signUpWithGoogle(context);
                        },
                      ),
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

  void _signUpWithGoogle(BuildContext context) async {
    try {
      EasyLoading.show();
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        EasyLoading.dismiss();
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await auth.signInWithCredential(credential);

      // Check if user exists in Firestore
      final userDoc = await firestore
          .collection("users")
          .doc(userCredential.user!.uid)
          .get();

      final userType = context.read<AppProvider>().userType;

      if (!userDoc.exists) {
        // New user, save their data
        await firestore.collection("users").doc(userCredential.user!.uid).set({
          "fullName": userCredential.user!.displayName ?? "User",
          "status": "Active",
          "email": userCredential.user!.email,
          "userType": userType.name,
          "complianceAccepted": false,
          "emailVerified": true, // Google accounts are verified
          "createdAt": FieldValue.serverTimestamp(),
          "photoURL": userCredential.user!.photoURL,
        });
      }

      EasyLoading.dismiss();
      if (!mounted) return;

      // Navigate based on user type
      if (userType == UserType.none) {
        // If no userType was selected (shouldn't happen with current flow), log out
        await auth.signOut();
        await GoogleSignIn().signOut();
        EasyLoading.showError("Please select a role before signing up");
        return;
      }

      // Check compliance... actually let the router handle it
      // So we just finish here, the authStateChanges will trigger the router
    } catch (e) {
      EasyLoading.showError("Google sign up failed");
      debugPrint("Google signup error: $e");
    }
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
      // Create user account
      await auth.createUserWithEmailAndPassword(
          email: emailController.text.trim(),
          password: passwordController.text.trim());

      // Send email verification
      await auth.currentUser?.sendEmailVerification();

      if (!mounted) return;

      // Save user data to Firestore
      var userType = context.read<AppProvider>().userType;
      await firestore.collection("users").doc(auth.currentUser!.uid).set({
        "fullName": fullNameController.text.trim(),
        "status": "Active",
        "email": emailController.text.trim(),
        "userType": userType.name,
        "complianceAccepted": false,
        "emailVerified": false,
        "createdAt": FieldValue.serverTimestamp(),
      });

      EasyLoading.dismiss();

      // Navigate to email verification screen
      if (!mounted) return;

      openNewScreen(
        context,
        const EmailVerificationScreen(),
      );
    } on FirebaseAuthException catch (e) {
      String errorMessage = "Unable to create user";
      if (e.code == 'email-already-in-use') {
        errorMessage = "The email address is already in use.";
      } else if (e.code == 'invalid-email') {
        errorMessage = "The email address is badly formatted.";
      } else if (e.code == 'weak-password') {
        errorMessage = "The password is too weak.";
      } else if (e.code == 'too-many-requests') {
        errorMessage = "Too many attempts. Please try again later.";
      }
      EasyLoading.showError(errorMessage);
    } catch (e) {
      EasyLoading.showError("An unexpected error occurred");
    }
  }
}

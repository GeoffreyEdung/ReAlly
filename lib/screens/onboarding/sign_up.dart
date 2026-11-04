import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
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
import 'package:really/components/primary/select_role.dart';
import 'package:really/screens/onboarding/email_verification_screen.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/components/primary/message_dialog.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/utils/text_validator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:really/screens/broker/bottom tabs/broker_buttom_tabs.dart';
import 'package:really/screens/ally/bottom tabs/ally_buttom_tabs.dart';
import 'package:really/screens/sign_wrangler/bottom tabs/sign_wrangler_buttom_tabs.dart';
import 'package:really/components/layout/desktop_container.dart';
import 'package:really/screens/onboarding/profile_setup_screen.dart';
import 'package:really/screens/onboarding/pending_approval_screen.dart';
import 'package:really/screens/onboarding/compliance_screen.dart';
import 'package:really/components/constants/compliance_agreements.dart';
import 'package:really/services/auth_service.dart';
import 'package:really/services/notification_service.dart';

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
            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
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
                    textInputAction: TextInputAction.next,
                  ),
                  InputField(
                    controller: emailController,
                    hintText: "Type your email address",
                    fieldName: 'Email',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                  ),
                  InputField(
                    controller: passwordController,
                    hintText: "Enter your Password",
                    obscureText: _obscurePassword,
                    fieldName: 'Password',
                    textInputAction: TextInputAction.next,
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
                    textInputAction: TextInputAction.done,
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
                                    "Creating an account on ReAlly means you have agreed to\nour ",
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
                                  ..onTap = () => _launchURL("https://yourreally.info/privacy.html"),
                              ),
                              const TextSpan(text: " and "),
                              TextSpan(
                                text: "Terms of Service.",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                  fontSize: 12,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => _launchURL("https://yourreally.info/terms.html"),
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
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (!kIsWeb && Platform.isIOS) ...[
                          AuthOptionsBox(
                            icon: Icons.apple,
                            boxText: 'Apple',
                            onTap: () {
                              _signUpWithApple(context);
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        AuthOptionsBox(
                          image: Images.google,
                          boxText: 'Google',
                          onTap: () {
                            _signUpWithGoogle(context);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ));
          },
        ),
      ),
    );
  }

  void _signUpWithGoogle(BuildContext context) async {
    FocusScope.of(context).unfocus();
    UserType selectedUserType = context.read<AppProvider>().userType;
    if (selectedUserType == UserType.none) {
      final chosen = await showDialog<UserType>(
        context: context,
        builder: (_) => const SelectRoleDialog(),
      );
      if (chosen == null || !context.mounted) return;
      context.read<AppProvider>().setUserType(chosen);
      selectedUserType = chosen;
    }

    try {
      EasyLoading.show(status: "Signing in with Google...");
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

      final userDoc = await firestore
          .collection("users")
          .doc(userCredential.user!.uid)
          .get();

      final bool isNewUser = !userDoc.exists;

      if (isNewUser) {
        await firestore.collection("users").doc(userCredential.user!.uid).set(Sanitizer.sanitizeMap({
          "fullName": userCredential.user!.displayName ?? "User",
          "status": "Active",
          "email": userCredential.user!.email,
          "userType": selectedUserType.name,
          "complianceAccepted": false,
          "emailVerified": true,
          "createdAt": FieldValue.serverTimestamp(),
          "photoURL": userCredential.user!.photoURL,
        }));
      }

      final data = isNewUser
          ? null
          : (await firestore.collection("users").doc(userCredential.user!.uid).get()).data()!;
          
      final userType = isNewUser ? selectedUserType : fromString(data!['userType']);
      final userName = isNewUser ? (userCredential.user!.displayName ?? "User") : data!["fullName"];

      EasyLoading.dismiss();
      if (!context.mounted) return;

      context.read<AppProvider>().setUserType(userType);
      context.read<AppProvider>().setUserName(userName);

      await NotificationService().initialize();
      if (!context.mounted) return;

      if (isNewUser) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => DesktopContainer(child: ProfileSetupScreen(userType: userType)),
          ),
          (route) => false,
        );
      } else {
        _navigateExistingUser(Navigator.of(context), userType, data!);
      }
    } catch (e) {
      EasyLoading.dismiss();
      if (!context.mounted) return;
      showMessageDialog(
        context: context,
        title: "Sign Up Failed",
        message: "Something went wrong during Google sign up. Please try again.",
        isError: true,
      );
    }
  }

  void _navigateExistingUser(NavigatorState nav, UserType userType, Map<String, dynamic> data) async {
    if (userType == UserType.none) {
      final chosen = await showDialog<UserType>(
        context: nav.context,
        builder: (_) => const SelectRoleDialog(),
      );
      if (chosen == null) return;
      userType = chosen;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance.collection("users").doc(uid).set({
          "userType": userType.name,
        }, SetOptions(merge: true));
      }
      if (mounted) {
        context.read<AppProvider>().setUserType(userType);
      }
    }

    final bool profileCompleted = data['profileCompleted'] ?? false;
    if (!profileCompleted) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(
            builder: (_) => DesktopContainer(child: ProfileSetupScreen(userType: userType))),
        (route) => false,
      );
      return;
    }

    final bool complianceAccepted = data['complianceAccepted'] ?? false;
    if (!complianceAccepted) {
      bool needsDocs = userType == UserType.signWrangler;
      nav.pushAndRemoveUntil(
        MaterialPageRoute(
            builder: (_) => ComplianceScreen(
                  agreementText: ComplianceAgreements.getForType(userType),
                  userType: userType,
                  requiresDocuments: needsDocs,
                )),
        (route) => false,
      );
      return;
    }

    final bool isApproved = data['isApproved'] ?? false;
    final bool requiresApproval =
        userType == UserType.ally || userType == UserType.signWrangler;

    if (requiresApproval && !isApproved) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(
            builder: (_) =>
                const DesktopContainer(child: PendingApprovalScreen())),
        (route) => false,
      );
      return;
    }

    if (userType == UserType.broker) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(
            builder: (_) =>
                const DesktopContainer(child: BrokerBottomTabsScreen())),
        (route) => false,
      );
    } else if (userType == UserType.ally) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(
            builder: (_) =>
                const DesktopContainer(child: AllyBottomTabsScreen())),
        (route) => false,
      );
    } else if (userType == UserType.signWrangler) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(
            builder: (_) => const DesktopContainer(
                child: SignWranglerBottomTabsScreen())),
        (route) => false,
      );
    }
  }

  void _signUpWithApple(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final appProvider = context.read<AppProvider>();
    final nav = Navigator.of(context);
    UserType selectedUserType = appProvider.userType;
    if (selectedUserType == UserType.none) {
      final chosen = await showDialog<UserType>(
        context: context,
        builder: (_) => const SelectRoleDialog(),
      );
      if (chosen == null || !context.mounted) return;
      appProvider.setUserType(chosen);
      selectedUserType = chosen;
    }

    try {
      EasyLoading.show(status: "Signing up with Apple...");
      final authResult = await AuthService().signInWithApple();
      if (authResult == null) {
        EasyLoading.dismiss();
        return; // User canceled
      }

      final userCredential = authResult.userCredential;
      final userDoc = await firestore
          .collection("users")
          .doc(userCredential.user!.uid)
          .get();

      final bool isNewUser = !userDoc.exists;

      if (isNewUser) {
        String displayName = authResult.fullName ?? "";
        if (displayName.isEmpty) {
          displayName = userCredential.user?.displayName ?? "";
        }
        if (displayName.isEmpty) {
          displayName = "ReAlly Member";
        }

        await firestore.collection("users").doc(userCredential.user!.uid).set(Sanitizer.sanitizeMap({
          "fullName": displayName,
          "status": "Active",
          "email": userCredential.user?.email ?? authResult.email ?? "",
          "userType": selectedUserType.name,
          "complianceAccepted": false,
          "emailVerified": true,
          "createdAt": FieldValue.serverTimestamp(),
        }));
      }

      final userData = isNewUser
          ? (await firestore.collection("users").doc(userCredential.user!.uid).get()).data()!
          : userDoc.data()!;

      final userType = fromString(userData['userType']);
      final userName = userData["fullName"] ?? "User";

      EasyLoading.dismiss();
      if (!mounted) return;

      appProvider.setUserType(userType);
      appProvider.setUserName(userName);

      await NotificationService().initialize();

      if (isNewUser) {
        nav.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => DesktopContainer(child: ProfileSetupScreen(userType: selectedUserType)),
          ),
          (route) => false,
        );
      } else {
        _navigateExistingUser(nav, userType, userData);
      }
    } on FirebaseAuthException catch (e) {
      EasyLoading.dismiss();
      if (e.code == 'operation-not-allowed') {
        EasyLoading.showError("Apple Sign-In is being provisioned. Please use Email or Google.");
      } else {
        EasyLoading.showError(e.message ?? "Apple sign up failed");
      }
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Apple sign-up could not be completed. Please try again or use another sign-in method.");
    }
  }

  void signUp(BuildContext context) async {
    FocusScope.of(context).unfocus();
    UserType selectedUserType = context.read<AppProvider>().userType;
    if (selectedUserType == UserType.none) {
      final chosen = await showDialog<UserType>(
        context: context,
        builder: (_) => const SelectRoleDialog(),
      );
      if (chosen == null || !context.mounted) return;
      context.read<AppProvider>().setUserType(chosen);
      selectedUserType = chosen;
    }

    if (isInValid(fullNameController) ||
        isInValid(emailController) ||
        isInValid(passwordController) ||
        isInValid(confirmPasswordController)) {
      EasyLoading.showError("Please complete all fields");
      return;
    } else if (!isValidEmail(emailController.text)) {
      EasyLoading.showError("Please enter a valid email address");
      return;
    } else if (passwordController.text != confirmPasswordController.text) {
      EasyLoading.showError("Password and confirm password must match");
      return;
    } else if (passwordController.text.length < 8) {
      EasyLoading.showError("Password must be at least 8 characters");
      return;
    }

    final nav = Navigator.of(context);
    EasyLoading.show(status: "Creating account...");

    try {
      await auth.createUserWithEmailAndPassword(
          email: emailController.text.trim(),
          password: passwordController.text.trim());

      await auth.currentUser?.sendEmailVerification();

      final userData = Sanitizer.sanitizeMap({
        "fullName": fullNameController.text.trim(),
        "status": "Active",
        "email": emailController.text.trim().toLowerCase(),
        "userType": selectedUserType.name,
        "complianceAccepted": false,
        "emailVerified": false,
        "createdAt": FieldValue.serverTimestamp(),
      });

      await firestore
          .collection("users")
          .doc(auth.currentUser!.uid)
          .set(userData);

      EasyLoading.dismiss();

      if (!mounted) return;

      nav.push(
        MaterialPageRoute(builder: (_) => const EmailVerificationScreen()),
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

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      EasyLoading.showError("Could not launch $url");
    }
  }
}

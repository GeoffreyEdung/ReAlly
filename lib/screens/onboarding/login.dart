import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/auth_options.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/components/primary/select_role.dart';
import 'package:really/services/auth_service.dart';
import 'package:really/services/notification_service.dart';
import 'package:really/screens/onboarding/reset_password.dart';
import 'package:really/screens/onboarding/sign_up.dart';
import 'package:really/screens/onboarding/pending_approval_screen.dart';
import 'package:really/screens/onboarding/profile_setup_screen.dart';
import 'package:really/screens/onboarding/compliance_screen.dart';
import 'package:really/components/constants/compliance_agreements.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/screens/broker/bottom%20tabs/broker_buttom_tabs.dart';
import 'package:really/screens/ally/bottom%20tabs/ally_buttom_tabs.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/sign_wrangler_buttom_tabs.dart';
// import 'package:really/screens/ad_rep/bottom%20tabs/ad_rep_bottom_tabs.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/text_validator.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/components/layout/desktop_container.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _obscurePassword = true;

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
                    Text(
                      "Sign in to manage your properties, bookings, and team.",
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 25),
                    InputField(
                      controller: emailController,
                      hintText: "Type your email address",
                      fieldName: 'Email',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),
                    InputField(
                      controller: passwordController,
                      hintText: "Enter your password",
                      fieldName: 'Password',
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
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
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Spacer(),
                        InkWell(
                          onTap: () {
                            openNewScreen(context, ResetPasswordScreen());
                          },
                          child: Text(
                            "Forgot password?",
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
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
                          onTap: () async {
                            final chosenType = await showDialog<UserType>(
                              context: context,
                              builder: (_) => const SelectRoleDialog(),
                            );
                            if (chosenType == null || !context.mounted) return;
                            context.read<AppProvider>().setUserType(chosenType);
                            openNewScreen(context, const SignupScreen());
                          },
                          child: Text(
                            "Create account",
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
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
                                _loginWithApple(context);
                              },
                            ),
                            const SizedBox(height: 16),
                          ],
                          AuthOptionsBox(
                            image: Images.google,
                            boxText: 'Google',
                            onTap: () {
                              _loginWithGoogle(context);
                            },
                          ),
                        ],
                      ),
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

  void _navigateForUser(NavigatorState nav, UserType userType, Map<String, dynamic> data) {
    if (userType == UserType.none) {
      return;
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

  void _loginWithGoogle(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final appProvider = context.read<AppProvider>();
    final nav = Navigator.of(context);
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

      final userDoc = await firestore
          .collection("users")
          .doc(userCredential.user!.uid)
          .get();

      if (!userDoc.exists) {
        EasyLoading.dismiss();
        if (!context.mounted) return;

        final chosenType = await showDialog<UserType>(
          context: context,
          builder: (_) => const SelectRoleDialog(),
        );

        if (chosenType == null) {
          await auth.signOut();
          await GoogleSignIn().signOut();
          return;
        }

        EasyLoading.show(status: "Setting up account...");
        final newUserData = Sanitizer.sanitizeMap({
          "fullName": userCredential.user!.displayName ?? "User",
          "status": "Active",
          "email": userCredential.user!.email,
          "userType": chosenType.name,
          "complianceAccepted": false,
          "emailVerified": true,
          "createdAt": FieldValue.serverTimestamp(),
          "photoURL": userCredential.user!.photoURL,
        });

        await firestore
            .collection("users")
            .doc(userCredential.user!.uid)
            .set(newUserData);

        EasyLoading.dismiss();
        if (!mounted) return;

        appProvider.setUserType(chosenType);
        appProvider.setUserName(userCredential.user!.displayName ?? "User");

        await NotificationService().initialize();

        nav.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => DesktopContainer(
                child: ProfileSetupScreen(userType: chosenType)),
          ),
          (route) => false,
        );
        return;
      }

      final data = userDoc.data()!;
      UserType userType = fromString(data['userType']);

      if (userType == UserType.none) {
        EasyLoading.dismiss();
        if (!context.mounted) return;

        final chosenType = await showDialog<UserType>(
          context: context,
          builder: (_) => const SelectRoleDialog(),
        );

        if (chosenType == null) {
          await auth.signOut();
          await GoogleSignIn().signOut();
          return;
        }

        userType = chosenType;
        await firestore.collection("users").doc(userCredential.user!.uid).set({
          "userType": userType.name,
        }, SetOptions(merge: true));
        data['userType'] = userType.name;
        EasyLoading.show();
      }

      final userName = data["fullName"];

      EasyLoading.dismiss();
      if (!mounted) return;

      appProvider.setUserType(userType);
      appProvider.setUserName(userName ?? "");
      
      // Initialize notifications to save FCM token for the newly logged in user
      await NotificationService().initialize();

      _navigateForUser(nav, userType, data);
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Google login failed");
    }
  }

  void _loginWithApple(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final appProvider = context.read<AppProvider>();
    final nav = Navigator.of(context);
    try {
      EasyLoading.show(status: "Signing in with Apple...");
      final authResult = await AuthService().signInWithApple();
      if (authResult == null) {
        EasyLoading.dismiss();
        return; // User canceled Apple Sign In
      }

      final userCredential = authResult.userCredential;
      final userDoc = await firestore
          .collection("users")
          .doc(userCredential.user!.uid)
          .get();

      if (!userDoc.exists) {
        EasyLoading.dismiss();
        if (!context.mounted) return;

        final chosenType = await showDialog<UserType>(
          context: context,
          builder: (_) => const SelectRoleDialog(),
        );

        if (chosenType == null) {
          await auth.signOut();
          return;
        }

        EasyLoading.show(status: "Setting up account...");
        String displayName = authResult.fullName ?? "";
        if (displayName.isEmpty) {
          displayName = userCredential.user?.displayName ?? "";
        }
        if (displayName.isEmpty) {
          displayName = "ReAlly Member";
        }

        final newUserData = Sanitizer.sanitizeMap({
          "fullName": displayName,
          "status": "Active",
          "email": userCredential.user?.email ?? authResult.email ?? "",
          "userType": chosenType.name,
          "complianceAccepted": false,
          "emailVerified": true,
          "createdAt": FieldValue.serverTimestamp(),
        });

        await firestore
            .collection("users")
            .doc(userCredential.user!.uid)
            .set(newUserData);

        EasyLoading.dismiss();
        if (!mounted) return;

        appProvider.setUserType(chosenType);
        appProvider.setUserName(displayName);

        await NotificationService().initialize();

        nav.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => DesktopContainer(
                child: ProfileSetupScreen(userType: chosenType)),
          ),
          (route) => false,
        );
        return;
      }

      final data = userDoc.data()!;
      UserType userType = fromString(data['userType']);

      if (userType == UserType.none) {
        EasyLoading.dismiss();
        if (!context.mounted) return;

        final chosenType = await showDialog<UserType>(
          context: context,
          builder: (_) => const SelectRoleDialog(),
        );

        if (chosenType == null) {
          await auth.signOut();
          return;
        }

        userType = chosenType;
        await firestore.collection("users").doc(userCredential.user!.uid).set({
          "userType": userType.name,
        }, SetOptions(merge: true));
        data['userType'] = userType.name;
        EasyLoading.show();
      }

      final userName = data["fullName"] ?? authResult.fullName ?? "User";

      EasyLoading.dismiss();
      if (!mounted) return;

      appProvider.setUserType(userType);
      appProvider.setUserName(userName);

      await NotificationService().initialize();

      _navigateForUser(nav, userType, data);
    } on FirebaseAuthException catch (e) {
      EasyLoading.dismiss();
      if (e.code == 'operation-not-allowed') {
        EasyLoading.showError("Apple Sign-In is being provisioned. Please use Email or Google.");
      } else {
        EasyLoading.showError(e.message ?? "Apple login failed");
      }
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Apple sign-in could not be completed. Please try again or use another sign-in method.");
    }
  }

  void login(BuildContext context) async {
    FocusScope.of(context).unfocus();
    // Validate before showing loader — avoids a flash of the spinner on bad input
    if (isInValid(emailController) || isInValid(passwordController)) {
      EasyLoading.showError("Please complete all fields");
      return;
    } else if (!isValidEmail(emailController.text)) {
      EasyLoading.showError("Please enter a valid email address");
      return;
    }
    EasyLoading.show();

    final appProvider = context.read<AppProvider>();
    final nav = Navigator.of(context);

    try {
      final email = Sanitizer.sanitize(emailController.text);
      final password = passwordController.text.trim();

      await auth.signInWithEmailAndPassword(email: email, password: password);

      UserType userType = UserType.none;
      String? userName = "";

      var userInfo = (await firestore
              .collection("users")
              .doc(auth.currentUser!.uid)
              .get())
          .data();

      if (userInfo == null) {
        EasyLoading.showError("User profile not found.");
        await auth.signOut();
        return;
      }
      userType = fromString(userInfo['userType']);
      userName = userInfo["fullName"];

      if (userType == UserType.admin) {
        EasyLoading.showError("Administrators must log in via the Web CRM");
        await auth.signOut();
        return;
      }

      EasyLoading.dismiss();

      if (!mounted) return;

      appProvider.setUserType(userType);
      appProvider.setUserName(userName ?? "");
      
      // Initialize notifications to save FCM token for the newly logged in user
      await NotificationService().initialize();

      if (userType == UserType.none) {
        EasyLoading.dismiss();
        if (!context.mounted) return;
        final chosenType = await showDialog<UserType>(
          context: context,
          builder: (_) => const SelectRoleDialog(),
        );
        if (chosenType == null) {
          await auth.signOut();
          return;
        }
        userType = chosenType;
        await firestore.collection("users").doc(auth.currentUser!.uid).set({
          "userType": userType.name,
        }, SetOptions(merge: true));
        userInfo['userType'] = userType.name;
        appProvider.setUserType(userType);
      }

      _navigateForUser(nav, userType, userInfo);
    } on FirebaseAuthException catch (e) {
      String errorMessage = "Unable to login";
      if (e.code == 'user-not-found') {
        errorMessage = "No user found for that email.";
      } else if (e.code == 'wrong-password') {
        errorMessage = "Wrong password provided.";
      } else if (e.code == 'invalid-email') {
        errorMessage = "The email address is badly formatted.";
      } else if (e.code == 'user-disabled') {
        errorMessage = "This user has been disabled.";
      } else if (e.code == 'too-many-requests') {
        errorMessage = "Too many attempts. Please try again later.";
      }
      EasyLoading.showError(errorMessage);
    } catch (e) {
      EasyLoading.showError("An unexpected error occurred");
    }
  }
}

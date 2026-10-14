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
import 'package:really/services/auth_service.dart';
import 'package:really/services/notification_service.dart';
import 'package:really/screens/onboarding/reset_password.dart';
import 'package:really/screens/onboarding/sign_up.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/screens/broker/bottom%20tabs/broker_buttom_tabs.dart';
import 'package:really/screens/ally/bottom%20tabs/ally_buttom_tabs.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/sign_wrangler_buttom_tabs.dart';
// import 'package:really/screens/ad_rep/bottom%20tabs/ad_rep_bottom_tabs.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/components/primary/message_dialog.dart';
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
                          onTap: () {
                            openNewScreen(context, SignupScreen());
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
                          AuthOptionsBox(
                            image: Images.google,
                            boxText: 'Google',
                            onTap: () {
                              _loginWithGoogle(context);
                            },
                          ),
                          if (!kIsWeb && Platform.isIOS) ...[
                            const SizedBox(height: 16),
                            AuthOptionsBox(
                              icon: Icons.apple,
                              boxText: 'Apple',
                              onTap: () {
                                _loginWithApple(context);
                              },
                            ),
                          ],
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
        await auth.signOut();
        await GoogleSignIn().signOut();
        EasyLoading.dismiss();
        if (!context.mounted) return;
        showMessageDialog(
          context: context,
          title: "Account Not Found",
          message:
              "We couldn't find an account associated with this Google profile. Please sign up first.",
          isError: true,
        );
        return;
      }

      final data = userDoc.data()!;
      final userType = fromString(data['userType']);
      final userName = data["fullName"];

      EasyLoading.dismiss();
      if (!mounted) return;

      appProvider.setUserType(userType);
      appProvider.setUserName(userName);
      
      // Initialize notifications to save FCM token for the newly logged in user
      await NotificationService().initialize();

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
      // } else if (userType == UserType.adSalesRep) {
      //   nav.pushAndRemoveUntil(
      //     MaterialPageRoute(
      //         builder: (_) =>
      //             const DesktopContainer(child: AdRepBottomTabsScreen())),
      //     (route) => false,
      //   );
      }
    } catch (e) {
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
        await auth.signOut();
        EasyLoading.dismiss();
        if (!context.mounted) return;
        showMessageDialog(
          context: context,
          title: "Account Not Found",
          message:
              "We couldn't find an account associated with this Apple ID. Please sign up first.",
          isError: true,
        );
        return;
      }

      final data = userDoc.data()!;
      final userType = fromString(data['userType']);
      final userName = data["fullName"] ?? authResult.fullName ?? "User";

      EasyLoading.dismiss();
      if (!mounted) return;

      appProvider.setUserType(userType);
      appProvider.setUserName(userName);

      await NotificationService().initialize();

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
      // } else if (userType == UserType.adSalesRep) {
      //   nav.pushAndRemoveUntil(
      //     MaterialPageRoute(
      //         builder: (_) =>
      //             const DesktopContainer(child: AdRepBottomTabsScreen())),
      //     (route) => false,
      //   );
      }
    } on FirebaseAuthException catch (e) {
      EasyLoading.dismiss();
      if (e.code == 'operation-not-allowed') {
        EasyLoading.showError("Apple Sign-In is being provisioned. Please use Email or Google.");
      } else {
        EasyLoading.showError(e.message ?? "Apple login failed");
      }
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Apple login failed: ${e.toString()}");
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
      // } else if (userType == UserType.adSalesRep) {
      //   nav.pushAndRemoveUntil(
      //     MaterialPageRoute(
      //         builder: (_) =>
      //             const DesktopContainer(child: AdRepBottomTabsScreen())),
      //     (route) => false,
      //   );
      }
 else {
        EasyLoading.showError("Invalid user type.");
        await auth.signOut();
      }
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

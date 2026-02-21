import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/select_role.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/screens/onboarding/login.dart';
import 'package:really/screens/onboarding/sign_up.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReallyColors.slateDark,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Center(
                  child: Image.asset(Images.logo),
                ),
                SizedBox(height: 20),
                ActionButton(
                    title: "Get started",
                    onPressed: () {
                      showSelectRoleDialog(context: context);
                    }),
                SizedBox(height: 20),
                ActionButton(
                    buttonColor: Colors.white,
                    buttonTextColor: ReallyColors.slateDark,
                    title: "Login",
                    onPressed: () {
                      openNewScreen(context, LoginScreen());
                    }),
              ],
            ),
          );
        },
      ),
    );
  }

  void showSelectRoleDialog({required BuildContext context}) async {
    final chosenType = await showDialog<UserType>(
      context: context,
      builder: (_) => SelectRoleDialog(),
    );
    if (chosenType == null) return;

    if (!context.mounted) return;

    context.read<AppProvider>().setUserType(chosenType);
    openNewScreen(context, SignupScreen());
  }
}

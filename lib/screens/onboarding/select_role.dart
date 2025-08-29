import 'package:flutter/material.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/role_options.dart';
import 'package:really/screens/onboarding/login.dart';
import 'package:really/screens/onboarding/sign_up.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';

class SelectRoleScreen extends StatefulWidget {
  const SelectRoleScreen({super.key});

  @override
  State<SelectRoleScreen> createState() => _SelectRoleScreenState();
}

class _SelectRoleScreenState extends State<SelectRoleScreen> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    Text("Select your role",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 26),),
                    SizedBox(height: 60),
                    RoleOptionsBox(boxText: "Agent", onTap: () {}),
                    RoleOptionsBox(boxText: "Photographer", onTap: () {}),
                    RoleOptionsBox(boxText: "Admin", onTap: () {}),
                    SizedBox(height: 160),
                    ActionButton(title: "Get started", onPressed: () {
                      openNewScreen(context, SignupScreen());
                    }),
                    SizedBox(height: 20),
                    ActionButton(buttonColor: Colors.white, title: "Login",  buttonTextColor: Colors.black, onPressed: () {
                      openNewScreen(context, LoginScreen());
                    }),
                  ],
                )),
            ],
          ),
        );
            }),
      ));
  }
}

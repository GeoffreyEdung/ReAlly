import 'package:flutter/material.dart';
import 'package:really/components/primary/role_options.dart';
import 'package:really/components/constants/user_type.dart';

class SelectRoleDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Select your role",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
            SizedBox(height: 40),
            RoleOptionsBox(
              boxText: "Agent",
              onTap: () {
                selectRole(context, UserType.agent);
              },
            ),
            RoleOptionsBox(
              boxText: "Freelancer",
              onTap: () {
                selectRole(context, UserType.freelancer);
              },
            ),
            // if (isLogin) RoleOptionsBox(boxText: "Admin", onTap: onTap),
          ],
        ),
      ),
    );
  }

  void selectRole(BuildContext context, UserType userType) {
    Navigator.pop(context, userType);
  }
}

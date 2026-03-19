import 'package:flutter/material.dart';
import 'package:really/components/primary/role_options.dart';
import 'package:really/components/constants/user_type.dart';

class SelectRoleDialog extends StatelessWidget {
  const SelectRoleDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Select your role",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
            SizedBox(height: 40),
            RoleOptionsBox(
              boxText: "Broker",
              onTap: () {
                selectRole(context, UserType.broker);
              },
            ),
            RoleOptionsBox(
              boxText: "Ally",
              onTap: () {
                selectRole(context, UserType.ally);
              },
            ),
            RoleOptionsBox(
              boxText: "Sign wranler",
              onTap: () {
                selectRole(context, UserType.signWrangler);
              },
            ),
            RoleOptionsBox(
              boxText: "Ad Sales Rep",
              onTap: () {
                selectRole(context, UserType.adSalesRep);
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

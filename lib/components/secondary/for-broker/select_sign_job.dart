import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/role_options.dart';
import 'package:really/screens/broker/others/home/sign_dispatch_screen.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';

class SelectSignJobDialog extends StatelessWidget {
  const SelectSignJobDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RoleOptionsBox(
              boxText: "Add sign",
              onTap: () {
                final prov = context.read<AppProvider>();
                prov.setBookingMode("add");
                prov.serviceTitle = "Sign Installation";
                Navigator.pop(context);
                openNewScreen(
                  context,
                  const SignDispatchScreen(isInstall: true),
                );
              },
            ),
            RoleOptionsBox(
              boxText: "Remove sign",
              onTap: () {
                final prov = context.read<AppProvider>();
                prov.setBookingMode("remove");
                prov.serviceTitle = "Sign Removal";
                Navigator.pop(context);
                openNewScreen(
                  context,
                  const SignDispatchScreen(isInstall: false),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

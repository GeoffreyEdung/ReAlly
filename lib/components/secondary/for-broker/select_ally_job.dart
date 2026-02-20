import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/role_options.dart';
import 'package:really/screens/broker/others/home/add_property.dart';
import 'package:really/screens/broker/others/home/select_ally.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';

class SelectAllyJobDialog extends StatelessWidget {
  const SelectAllyJobDialog({super.key});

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
              boxText: "General marketing",
              onTap: () {
                context.read<AppProvider>().setBookingMode("general");
                openNewScreen(
                    context,
                    SelectAllyScreen(
                      freelancerType: 'ally',
                    ));
              },
            ),
            RoleOptionsBox(
              boxText: "Add property",
              onTap: () {
                context.read<AppProvider>().setBookingMode("property");
                openNewScreen(context, AddPropertyScreen());
              },
            ),
          ],
        ),
      ),
    );
  }
}

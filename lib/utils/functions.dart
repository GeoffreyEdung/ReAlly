import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:really/screens/broker/bottom%20tabs/broker_buttom_tabs.dart';
import 'package:really/screens/onboarding/splash_screen.dart';
import 'package:really/screens/ally/bottom%20tabs/ally_buttom_tabs.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/sign_wrangler_buttom_tabs.dart';
import 'package:really/utils/really_colors.dart';

openNewScreen(BuildContext context, Widget screenName) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => screenName),
  );
}

void openNewwScreen(BuildContext context, Widget screenName) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => screenName),
    (Route<dynamic> route) => false,
  );
}

void openBrokerBottomTabsScreen(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => BrokerBottomTabsScreen()),
    (Route<dynamic> route) => false,
  );
}

void openAllyBottomTabsScreen(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => AllyBottomTabsScreen()),
    (Route<dynamic> route) => false,
  );
}

void openSignWranglerBottomTabsScreen(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => SignWranglerBottomTabsScreen()),
    (Route<dynamic> route) => false,
  );
}

Future<void> showSignOutDialog(
  BuildContext context,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        backgroundColor: ReallyColors.lightGray4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          "Sign Out",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          "Are you sure you want to sign out?",
          style: TextStyle(
              fontSize: 14,
              color: ReallyColors.semiTransparent2,
              fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("No", style: TextStyle(color: Colors.black87)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text("Yes", style: TextStyle(color: Colors.red)),
          ),
        ],
      );
    },
  );

  if (confirmed == true) {
    if (!context.mounted) return;
    signOutUser(context);
  }
}

void signOutUser(BuildContext context) async {
  await FirebaseAuth.instance.signOut();
  if (!context.mounted) return;
  openNewwScreen(context, SplashScreen());
}

// Future<File?> pickImage(ImageSource source) async {
//   final ImagePicker imagePicker = ImagePicker();
//   XFile? file = await imagePicker.pickImage(source: source);
//   if (file != null) {
//     return File(file.path);
//   }

//   EasyLoading.showError("No Image Selected");
//   return null;
// }

// Future<List<int>> selectFile() async {
//   final result = await FilePicker.platform.pickFiles(allowMultiple: false);

//   if (result == null) {
//     EasyLoading.showError("No file selected");
//     throw Exception("No file selected");
//   }

//   final path = result.files.single.path;

//   if (path == null) {
//     EasyLoading.showError("Failed to get file path");
//     throw Exception("Failed to get file path");
//   }

//   final file = File(path);

//   if (!(await file.exists())) {
//     EasyLoading.showError("File doesn't exist");
//     throw Exception("File doesn't exist");
//   }

//   return await file.readAsBytes();
// }

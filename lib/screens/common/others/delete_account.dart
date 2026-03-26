import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/utils/really_colors.dart';

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  bool _isConfirmed = false;

  Future<void> _handleDeletion() async {
    if (!_isConfirmed) return;

    EasyLoading.show(status: 'Deleting account...');
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // 1. Delete user document from Firestore
      await FirebaseFirestore.instance.collection('users').doc(user.uid).delete();

      // 2. Delete the Auth account
      await user.delete();

      EasyLoading.showSuccess("Account permanently deleted.");
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        EasyLoading.showError("Security: Please sign out and sign back in before deleting your account.");
      } else {
        EasyLoading.showError("Deletion failed: ${e.message}");
      }
    } catch (e) {
      EasyLoading.showError("An unexpected error occurred.");
    } finally {
      EasyLoading.dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Delete Account")),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.warning_amber_rounded, size: 80, color: Colors.red),
            const SizedBox(height: 24),
            const Text(
              "Are you sure you want to delete your account?",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              "This action is permanent and cannot be undone. All your bookings, messages, and profile data will be permanently removed from the ReAlly platform.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const Spacer(),
            CheckboxListTile(
              value: _isConfirmed,
              onChanged: (val) => setState(() => _isConfirmed = val ?? false),
              title: const Text("I understand that this action is permanent", style: TextStyle(fontSize: 13)),
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: ReallyColors.deepBlue2,
            ),
            const SizedBox(height: 24),
            ActionButton(
              title: "Permanently Delete My Account",
              buttonColor: _isConfirmed ? Colors.red : Colors.grey,
              onPressed: _isConfirmed ? _handleDeletion : () {},
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel and Go Back", style: TextStyle(color: Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }
}

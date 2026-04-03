import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Deletes the current user's account and their personal data from Firestore.
  /// This is a mandatory requirement for App Store and Google Play.
  Future<bool> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      EasyLoading.show(status: 'Deleting account...');

      // 1. Delete Firestore User Document (PII Cleanup)
      // This is crucial for privacy compliance (GDPR/CCPA/Apple rules).
      await _firestore.collection('users').doc(user.uid).delete();

      // 2. Delete Auth Account
      // Note: Re-authentication might be required if the token is stale.
      // If it fails with 'requires-recent-login', the caller should handle it.
      await user.delete();

      EasyLoading.showSuccess('Account successfully deleted');
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        EasyLoading.showError('Please log out and log back in to delete your account.');
      } else {
        EasyLoading.showError('Deletion failed: ${e.message}');
      }
      return false;
    } catch (e) {
      EasyLoading.showError('An error occurred during deletion');
      return false;
    } finally {
      EasyLoading.dismiss();
    }
  }
}

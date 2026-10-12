import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AppleAuthResult {
  final UserCredential userCredential;
  final String? fullName;
  final String? email;

  const AppleAuthResult({
    required this.userCredential,
    this.fullName,
    this.email,
  });
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static String _generateNonce([int length = 32]) {
    const charset = '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)]).join();
  }

  static String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Authenticates with Apple ID and exchanges credentials with Firebase Authentication.
  Future<AppleAuthResult?> signInWithApple() async {
    try {
      final rawNonce = _generateNonce();
      final nonce = _sha256ofString(rawNonce);

      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );

      final idToken = appleCredential.identityToken;
      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'invalid-credential',
          message: 'Apple did not return an identity token.',
        );
      }

      final OAuthProvider oAuthProvider = OAuthProvider('apple.com');
      final AuthCredential credential = oAuthProvider.credential(
        idToken: idToken,
        rawNonce: rawNonce,
        accessToken: appleCredential.authorizationCode,
      );

      final userCredential = await _auth.signInWithCredential(credential);

      // Extract full name if provided by Apple (only present on first authorization)
      String? fullName;
      if (appleCredential.givenName != null || appleCredential.familyName != null) {
        final given = appleCredential.givenName ?? '';
        final family = appleCredential.familyName ?? '';
        final combined = '$given $family'.trim();
        if (combined.isNotEmpty) {
          fullName = combined;
        }
      }

      if (fullName != null && (userCredential.user?.displayName == null || userCredential.user!.displayName!.isEmpty)) {
        await userCredential.user?.updateDisplayName(fullName);
      }

      return AppleAuthResult(
        userCredential: userCredential,
        fullName: fullName,
        email: appleCredential.email ?? userCredential.user?.email,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return null;
      }
      rethrow;
    }
  }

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

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class ValidatePaymentResult {
  final bool success;
  final String? message;
  final String? paymentIntentId;

  ValidatePaymentResult({
    required this.success,
    this.message,
    this.paymentIntentId,
  });
}

class StripePaymentService {
  static final StripePaymentService _instance =
      StripePaymentService._internal();

  factory StripePaymentService() {
    return _instance;
  }

  StripePaymentService._internal();

  String? _lastPaymentIntentId;

  String? get lastPaymentIntentId => _lastPaymentIntentId;

  Future<String?> initPaymentSheet({
    required String email,
    required double amount,
    required String bookingId,
    String currency = 'usd',
  }) async {
    try {
      EasyLoading.show(status: 'Initializing Payment...');

      // Force-refresh the auth token so Firebase Functions recognizes the user.
      // A stale / missing token is the most common cause of UNAUTHENTICATED errors.
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        EasyLoading.dismiss();
        EasyLoading.showError('You must be logged in to make a payment.');
        return null;
      }
      await user.getIdToken(true); // force refresh

      final HttpsCallable callable =
          FirebaseFunctions.instance.httpsCallable('createPaymentIntent');

      final result = await callable.call({
        'amount': (amount * 100).toInt(),
        'currency': currency,
        'email': email,
        'metadata': {
          'bookingId': bookingId,
        },
      });

      final data = result.data as Map<dynamic, dynamic>;
      final String paymentIntentId = data['paymentIntentId'] ?? '';
      _lastPaymentIntentId = paymentIntentId;

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          customFlow: false,
          merchantDisplayName: 'ReAlly App',
          paymentIntentClientSecret: data['paymentIntent'],
          customerEphemeralKeySecret: data['ephemeralKey'],
          customerId: data['customer'],
          appearance: PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: const Color(0xFFE8762C),
            ),
          ),
        ),
      );

      EasyLoading.dismiss();
      return paymentIntentId;
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError('Payment initialisation failed: $e');
      return null;
    }
  }

  Future<bool> initSetupSheet() async {
    try {
      EasyLoading.show(status: 'Initializing...');

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        EasyLoading.dismiss();
        EasyLoading.showError('You must be logged in to add a payment method.');
        return false;
      }
      await user.getIdToken(true); // force refresh to prevent UNAUTHENTICATED

      final HttpsCallable callable =
          FirebaseFunctions.instance.httpsCallable('createSetupIntent');

      final result = await callable.call({});

      final data = result.data as Map<dynamic, dynamic>;

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          customFlow: false,
          merchantDisplayName: 'ReAlly App',
          setupIntentClientSecret: data['setupIntent'],
          customerEphemeralKeySecret: data['ephemeralKey'],
          customerId: data['customer'],
          returnURL: 'flutterstripe://redirect',
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: Color(0xFFE8762C),
            ),
          ),
        ),
      );

      EasyLoading.dismiss();
      return true;
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError('Setup initialisation failed: $e');
      return false;
    }
  }

  Future<ValidatePaymentResult> presentPaymentSheet() async {
    try {
      await Stripe.instance.presentPaymentSheet();
      EasyLoading.showSuccess('Payment Successful!');
      return ValidatePaymentResult(
        success: true,
        message: 'Success',
        paymentIntentId: _lastPaymentIntentId,
      );
    } on StripeException catch (e) {
      if (e.error.code == FailureCode.Canceled) {
        return ValidatePaymentResult(
          success: false,
          message: 'Cancelled',
          paymentIntentId: _lastPaymentIntentId,
        );
      }
      return ValidatePaymentResult(
        success: false,
        message: e.error.localizedMessage,
        paymentIntentId: _lastPaymentIntentId,
      );
    } catch (e) {
      return ValidatePaymentResult(
        success: false,
        message: '$e',
        paymentIntentId: _lastPaymentIntentId,
      );
    }
  }
}

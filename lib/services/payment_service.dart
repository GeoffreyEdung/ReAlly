import 'package:cloud_functions/cloud_functions.dart';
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

  /// Initialize the Payment Sheet for a specific job/booking
  /// [amount] should be in cents (e.g., $10.00 = 1000)
  Future<bool> initPaymentSheet({
    required String email,
    required double amount,
    required String bookingId,
    String currency = 'usd',
  }) async {
    try {
      EasyLoading.show(status: 'Initializing Payment...');

      // 1. Create Payment Intent via Cloud Function
      final HttpsCallable callable =
          FirebaseFunctions.instance.httpsCallable('createPaymentIntent');

      final result = await callable.call({
        'amount': (amount * 100).toInt(), // convert to cents
        'currency': currency,
        'email': email,
        'metadata': {
          'bookingId': bookingId,
        },
      });

      final data = result.data as Map<dynamic, dynamic>;

      // 2. Initialize Stripe Payment Sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          customFlow: false,
          merchantDisplayName: 'ReAlly App',
          paymentIntentClientSecret: data['paymentIntent'],
          customerEphemeralKeySecret: data['ephemeralKey'],
          customerId: data['customer'],
          // style: ThemeMode.light,
          appearance: PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: Color(0xFF2E66E2), // ReAlly Brand Color?
            ),
          ),
        ),
      );

      EasyLoading.dismiss();
      return true;
    } catch (e) {
      EasyLoading.dismiss();
      debugPrint('Error initializing Payment Sheet: $e');
      EasyLoading.showError('Payment Init Failed: $e');
      return false;
    }
  }

  /// Display the Payment Sheet and confirm payment
  Future<ValidatePaymentResult> presentPaymentSheet() async {
    try {
      await Stripe.instance.presentPaymentSheet();

      EasyLoading.showSuccess('Payment Successful!');
      return ValidatePaymentResult(success: true, message: 'Success');
    } on StripeException catch (e) {
      debugPrint('Stripe Error: $e');
      if (e.error.code == FailureCode.Canceled) {
        return ValidatePaymentResult(success: false, message: 'Cancelled');
      }
      return ValidatePaymentResult(
          success: false, message: e.error.localizedMessage);
    } catch (e) {
      debugPrint('General Error: $e');
      return ValidatePaymentResult(success: false, message: '$e');
    }
  }
}

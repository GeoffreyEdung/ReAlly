import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:really/services/payment_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/components/secondary/for-broker/booking_summary_card.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/pricing_calculator.dart';
import 'package:really/utils/sanitizer.dart';

class PaymentSummaryScreen extends StatefulWidget {
  const PaymentSummaryScreen({super.key});

  @override
  State<PaymentSummaryScreen> createState() => _PaymentSummaryScreenState();
}

class _PaymentSummaryScreenState extends State<PaymentSummaryScreen> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Payment Summary',
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookingSummaryCard(
                title: provider.serviceTitle,
                address: provider.serviceAddress,
                dateTime:
                    "${provider.serviceDate?.year}/${provider.serviceDate?.month}/${provider.serviceDate?.day} at ${provider.serviceTime?.hour}:${provider.serviceTime?.minute}",
                type: provider.freelancerType,
              ),
              const SizedBox(height: 30),
  
              const Text(
                'Order Summary',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
  
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Service", style: TextStyle(fontSize: 15)),
                  Text(
                    "\$${provider.servicePrice.toStringAsFixed(2)}",
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
  
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Total",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "\$${provider.servicePrice.toStringAsFixed(2)}",
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
  
              const SizedBox(height: 50),
  
              ActionButton(
                title: _isProcessing ? "Processing..." : "Confirm & Pay",
                onPressed: _isProcessing
                    ? () {}
                    : () {
                        bookService();
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void bookService() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final provider = context.read<AppProvider>();
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      EasyLoading.showError("You must be logged in");
      setState(() => _isProcessing = false);
      return;
    }

    // 1. Initialize Payment
    String? paymentIntentId = await StripePaymentService().initPaymentSheet(
      email: user.email!,
      amount: provider.servicePrice,
      bookingId:
          "temp_${DateTime.now().millisecondsSinceEpoch}", // temporary ID
    );

    if (paymentIntentId == null || paymentIntentId.isEmpty) {
      setState(() => _isProcessing = false);
      return;
    }

    // 2. Present Payment Sheet
    final paymentResult = await StripePaymentService().presentPaymentSheet();

    if (!paymentResult.success) {
      EasyLoading.showError(paymentResult.message ?? "Payment Failed");
      setState(() => _isProcessing = false);
      return;
    }

    EasyLoading.show(status: "Finalizing Booking...");

    try {
      String propertyId = "";

      // 3. CREATE PROPERTY ONLY IF BOOKING MODE IS PROPERTY
      if (provider.bookingMode == "property") {
        final propertyRef = await firestore.collection("properties").add(Sanitizer.sanitizeMap({
          "agentId": user.uid,
          "address": provider.propertyAddress,
          "type": provider.propertyType,
          "squareFootage": provider.propertySquareFootage,
          "description": provider.propertyDescription,
          "createdAt": FieldValue.serverTimestamp(),
        }));

        propertyId = propertyRef.id;
        provider.propertyId = propertyId;
      }

      // 🛡️ SECURITY: Fetch Broker's official details for denormalization
      final brokerDoc = await firestore.collection("users").doc(user.uid).get();
      final String brokerageName = brokerDoc.data()?['brokerageName'] ?? "Independent";
      final String brokerLicense = brokerDoc.data()?['licenseNumber'] ?? "N/A";

      // 4. COMBINE DATE + TIME
      final DateTime fullDateTime = DateTime(
        provider.serviceDate!.year,
        provider.serviceDate!.month,
        provider.serviceDate!.day,
        provider.serviceTime?.hour ?? 0,
        provider.serviceTime?.minute ?? 0,
      );

      // 5. CALCULATE PAYOUT — respects per-user custom fee if admin has set one
      double? customFeePercentage;
      String freelancerName = "Unknown Freelancer";
      if (provider.freelancerId.isNotEmpty) {
        final allyDoc = await firestore.collection("users").doc(provider.freelancerId).get();
        final data = allyDoc.data();
        if (data != null) {
          freelancerName = data['fullName'] ?? data['brokerageName'] ?? "Unknown Freelancer";
          final customFee = data['customFeePercentage'];
          if (customFee != null) {
            customFeePercentage = (customFee as num).toDouble();
          }
        }
      }

      final double payoutAmount = PricingCalculator.calculateAllyPayout(
        provider.servicePrice,
        provider.isMyAlly,
        includeSignService: provider.needsSignService,
        customFeePercentage: customFeePercentage,
      );

      // 6. CREATE BOOKING — routes to signJobs if booking a Sign Wrangler directly
      String bookingId;
      final bool isDirectWranglerBooking = provider.freelancerType == 'signWrangler';

      if (isDirectWranglerBooking) {
        // Direct wrangler booking → save to signJobs so wrangler can see it
        final double wranglerPayout = PricingCalculator.calculateWranglerPayout(isInstall: true);

        // Determine the actual sign install date/time
        DateTime? signInstallDt;
        if (provider.signInstallDate != null) {
          signInstallDt = DateTime(
            provider.signInstallDate!.year,
            provider.signInstallDate!.month,
            provider.signInstallDate!.day,
            provider.signInstallTime?.hour ?? 0,
            provider.signInstallTime?.minute ?? 0,
          );
        }

        final signJobRef = await firestore.collection("signJobs").add(Sanitizer.sanitizeMap({
          "brokerId": user.uid,
          "brokerName": provider.userName,
          "brokerageName": brokerageName,
          "wranglerId": provider.freelancerId,
          "wranglerName": freelancerName,
          "jobType": provider.serviceTitle,
          "address": provider.serviceAddress,
          "pickupAddress": provider.pickupAddress,
          "notes": provider.serviceDescription,
          "scheduledDateTime": fullDateTime,
          if (signInstallDt != null) "signInstallDateTime": Timestamp.fromDate(signInstallDt),
          "charge": provider.servicePrice,
          "wranglerPayout": wranglerPayout,
          "isInstall": true,
          "status": "pending_acceptance",
          "paymentStatus": "Paid",
          "paymentIntentId": paymentIntentId,
          "stripePaymentIntent": paymentIntentId,
          "propertyId": provider.propertyId,
          "createdAt": FieldValue.serverTimestamp(),
          "lastMessage": "Payment confirmed. Awaiting your acceptance.",
          "lastMessageTime": FieldValue.serverTimestamp(),
          "lastMessageSenderId": "system",
          "isRead": false,
        }));
        bookingId = signJobRef.id;
      } else {
        // Standard photographer / ally booking → save to bookings as before
        DateTime? signInstallDt;
        if (provider.signInstallDate != null && provider.needsSignService) {
          signInstallDt = DateTime(
            provider.signInstallDate!.year,
            provider.signInstallDate!.month,
            provider.signInstallDate!.day,
            provider.signInstallTime?.hour ?? 0,
            provider.signInstallTime?.minute ?? 0,
          );
        }

        final bookingRef = await firestore.collection("bookings").add(Sanitizer.sanitizeMap({
          "agentId": user.uid,
          "agentName": provider.userName,
          "freelancerType": provider.freelancerType,
          "freelancerId": provider.freelancerId,
          "freelancerName": freelancerName,
          "propertyId": provider.propertyId,
          "status": "Awaiting Approval",
          "paymentStatus": "Paid",
          "paymentIntentId": paymentIntentId,
          "stripePaymentIntent": paymentIntentId,
          "serviceDateTime": fullDateTime,
          if (signInstallDt != null) "signInstallDateTime": Timestamp.fromDate(signInstallDt),
          "serviceAddress": provider.serviceAddress,
          "pickupAddress": provider.pickupAddress,
          "serviceTitle": provider.serviceTitle,
          "serviceDescription": provider.serviceDescription,
          "brokerageName": brokerageName,
          "brokerLicense": brokerLicense,
          "servicePrice": provider.servicePrice,
          "payoutAmount": payoutAmount,
          "isMyAlly": provider.isMyAlly,
          "needsSignService": provider.needsSignService,
          "createdAt": FieldValue.serverTimestamp(),
          "lastMessage": "Payment confirmed. Booking initiated.",
          "lastMessageTime": FieldValue.serverTimestamp(),
          "lastMessageSenderId": "system",
          "isRead": true,
        }));
        bookingId = bookingRef.id;

        // If this booking also requested a sign installation, create an open signJob for the job board
        if (provider.needsSignService) {
          final double wranglerPayout = PricingCalculator.calculateWranglerPayout(isInstall: true);
          await firestore.collection("signJobs").add(Sanitizer.sanitizeMap({
            "bookingId": bookingId, // link to the parent booking
            "brokerId": user.uid,
            "brokerName": provider.userName,
            "brokerageName": brokerageName,
            "jobType": "Sign Installation (with ${provider.serviceTitle})",
            "address": provider.serviceAddress,
            "pickupAddress": provider.pickupAddress,
            "notes": provider.serviceDescription,
            "scheduledDateTime": signInstallDt != null ? Timestamp.fromDate(signInstallDt) : fullDateTime,
            "charge": PricingCalculator.signServiceCharge,
            "wranglerPayout": wranglerPayout,
            "isInstall": true,
            "status": "open", // This makes it visible on the Wrangler job board
            "paymentStatus": "Paid",
            "paymentIntentId": paymentIntentId,
            "stripePaymentIntent": paymentIntentId,
            "propertyId": provider.propertyId,
            "createdAt": FieldValue.serverTimestamp(),
          }));
        }
      }

      provider.setBookingId(bookingId);

      // 7. NOTIFY FREELANCER
      if (provider.freelancerId.isNotEmpty) {
        await sendNotification(
          userId: provider.freelancerId,
          title: isDirectWranglerBooking
              ? "📋 New Direct Job Request"
              : "New Job Request",
          message:
              "You have a new request for ${provider.serviceTitle} at ${provider.serviceAddress}",
          type: "job_request",
          bookingId: bookingId,
        );
      }

      EasyLoading.dismiss();

      if (!mounted) return;

      showSuccessDialog(
        context: context,
        successMessage:
            "Payment Successful! Your service request has been sent.",
        onTap: () {
          provider.clearBookingInfo();
          openBrokerBottomTabsScreen(context);
        },
      );
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Unable to save booking: $e");
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}

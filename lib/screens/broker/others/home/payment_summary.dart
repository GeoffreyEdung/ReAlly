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
    bool initSuccess = await StripePaymentService().initPaymentSheet(
      email: user.email!,
      amount: provider.servicePrice,
      bookingId:
          "temp_${DateTime.now().millisecondsSinceEpoch}", // temporary ID
    );

    if (!initSuccess) {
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
      if (provider.freelancerId.isNotEmpty) {
        final allyDoc = await firestore.collection("users").doc(provider.freelancerId).get();
        final customFee = allyDoc.data()?['customFeePercentage'];
        if (customFee != null) {
          customFeePercentage = (customFee as num).toDouble();
        }
      }

      final double payoutAmount = PricingCalculator.calculateAllyPayout(
        provider.servicePrice,
        provider.isMyAlly,
        includeSignService: provider.needsSignService,
        customFeePercentage: customFeePercentage,
      );

      // 6. CREATE BOOKING — route to correct collection based on freelancer type
      // Sign Wranglers use 'signJobs'; all other freelancers use 'bookings'.
      final bool isSignWrangler = provider.freelancerType == 'signWrangler';
      final String targetCollection = isSignWrangler ? 'signJobs' : 'bookings';

      late DocumentReference bookingRef;

      if (isSignWrangler) {
        // Direct broker → Wrangler booking: pre-assign wranglerId so the job
        // shows up in the Wrangler's Pending tab under 'pending_acceptance'.
        bookingRef = await firestore.collection(targetCollection).add(Sanitizer.sanitizeMap({
          "brokerId": user.uid,
          "brokerName": provider.userName,
          "brokerageName": brokerageName,
          "wranglerId": provider.freelancerId,
          "wranglerName": provider.serviceTitle, // display name stored in serviceTitle
          "jobType": provider.serviceTitle,
          "address": provider.serviceAddress,
          "notes": provider.serviceDescription,
          "scheduledDateTime": fullDateTime,
          "charge": provider.servicePrice,
          "wranglerPayout": payoutAmount,
          "status": "pending_acceptance", // Wrangler must accept or reject
          "paymentStatus": "Paid",
          "stripePaymentIntent": paymentResult.paymentIntentId,
          "createdAt": FieldValue.serverTimestamp(),
          "lastMessage": "Payment confirmed. Awaiting wrangler acceptance.",
          "lastMessageTime": FieldValue.serverTimestamp(),
          "lastMessageSenderId": "system",
          "isRead": false,
        }));
      } else {
        // Standard booking for Ally / photographer
        bookingRef = await firestore.collection(targetCollection).add(Sanitizer.sanitizeMap({
          "agentId": user.uid,
          "agentName": provider.userName,
          "freelancerType": provider.freelancerType,
          "freelancerId": provider.freelancerId,
          "propertyId": provider.propertyId,
          "status": "Awaiting Approval",
          "paymentStatus": "Paid",
          "stripePaymentIntent": paymentResult.paymentIntentId,
          "serviceDateTime": fullDateTime,
          "serviceAddress": provider.serviceAddress,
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
      }

      provider.setBookingId(bookingRef.id);

      // 7. NOTIFY FREELANCER
      if (provider.freelancerId.isNotEmpty) {
        await sendNotification(
          userId: provider.freelancerId,
          title: isSignWrangler
              ? "📋 New Direct Sign Job — Action Required"
              : "New Job Request",
          message: isSignWrangler
              ? "A broker has directly requested your services at ${provider.serviceAddress}. Please accept or reject."
              : "You have a new request for ${provider.serviceTitle} at ${provider.serviceAddress}",
          type: isSignWrangler ? "sign_direct_booking" : "job_request",
          bookingId: bookingRef.id,
        );
      }

      EasyLoading.dismiss();

      if (!mounted) return;

      showSuccessDialog(
        context: context,
        successMessage:
            "Payment Successful! Your service request has been sent.",
        onTap: () {
          openBrokerBottomTabsScreen(context);
          provider.clearBookingInfo(); // cleanup
        },
      );
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Unable to save booking: $e");
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}

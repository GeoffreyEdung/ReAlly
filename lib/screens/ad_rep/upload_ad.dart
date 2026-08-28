import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/layout/desktop_container.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/utils/really_colors.dart';

class UploadAdScreen extends StatefulWidget {
  const UploadAdScreen({super.key});

  @override
  State<UploadAdScreen> createState() => _UploadAdScreenState();
}

class _UploadAdScreenState extends State<UploadAdScreen> {
  final TextEditingController _sponsorNameController = TextEditingController();
  final TextEditingController _sponsorEmailController = TextEditingController();
  final TextEditingController _sponsorPhoneController = TextEditingController();
  final TextEditingController _zipCodeController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  
  final ImagePicker _picker = ImagePicker();
  File? _imageFile;
  bool _isLoading = false;

  Future<void> _pickImage() async {
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() {
        _imageFile = File(picked.path);
      });
    }
  }

  Future<void> _processAdSale() async {
    if (_imageFile == null) {
      EasyLoading.showError("Please select a sponsor logo or banner image.");
      return;
    }

    final sponsorName = _sponsorNameController.text.trim();
    final sponsorEmail = _sponsorEmailController.text.trim();
    final zipCode = _zipCodeController.text.trim();
    final priceStr = _priceController.text.trim();
    final title = _titleController.text.trim();

    if (sponsorName.isEmpty || sponsorEmail.isEmpty || zipCode.isEmpty || priceStr.isEmpty || title.isEmpty) {
      EasyLoading.showError("Please fill out all required fields.");
      return;
    }

    if (zipCode.length != 5) {
      EasyLoading.showError("Please enter a valid 5-digit Zip Code.");
      return;
    }

    final price = double.tryParse(priceStr);
    if (price == null || price <= 0) {
      EasyLoading.showError("Please enter a valid monthly price.");
      return;
    }

    final url = _urlController.text.trim();
    if (url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
        EasyLoading.showError("Please enter a valid destination URL (e.g., https://example.com).");
        return;
      }
    }

    setState(() => _isLoading = true);
    EasyLoading.show(status: 'Processing Ad Sale...');

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      // 1. Upload Image to Storage
      final ref = FirebaseStorage.instance.ref().child('ads/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putFile(_imageFile!);
      final imageUrl = await ref.getDownloadURL();

      // 2. Save metadata to Firestore as "pending_payment"
      final docRef = await FirebaseFirestore.instance.collection('ads').add(Sanitizer.sanitizeMap({
        'title': title,
        'sponsorName': sponsorName,
        'sponsorEmail': sponsorEmail,
        'sponsorPhone': _sponsorPhoneController.text.trim(),
        'zipCode': zipCode,
        'specialMessage': _messageController.text.trim(),
        'imageUrl': imageUrl,
        'destinationUrl': url,
        'monthlyPrice': price,
        'clicks': 0,
        'impressions': 0,
        'status': 'pending_payment',
        'active': false,
        'ownerId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      }));

      // 3. Call Cloud Function to init Subscription
      final callable = FirebaseFunctions.instance.httpsCallable('createAdSubscription');
      final result = await callable.call({
        'sponsorEmail': sponsorEmail,
        'sponsorName': sponsorName,
        'monthlyPrice': (price * 100).round(), // Cents
        'zipCode': zipCode,
        'adId': docRef.id,
      });

      final clientSecret = result.data['clientSecret'];
      if (clientSecret == null) throw Exception("Failed to retrieve payment secret.");

      // 4. Init Stripe Payment Sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'ReAlly Ad Sales',
          billingDetails: BillingDetails(
            email: sponsorEmail,
            name: sponsorName,
          ),
        ),
      );

      EasyLoading.dismiss();

      // 5. Present Payment Sheet to collect Card details
      await Stripe.instance.presentPaymentSheet();

      // If we get here, payment succeeded. (Webhook handles the active flip)
      EasyLoading.showSuccess("Subscription Active! Ad is live.");
      if (mounted) Navigator.pop(context);

    } on StripeException catch (e) {
      EasyLoading.showError("Payment Cancelled or Failed.");
    } catch (e) {
      EasyLoading.showError("Error: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isLoading = false);
      if (EasyLoading.isShow) EasyLoading.dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DesktopContainer(
      child: Scaffold(
        appBar: AppBar(title: const Text("Sell Ad Placement")),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text("Sponsor Information", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ReallyColors.primaryOrange)),
              const SizedBox(height: 16),
              InputField(controller: _sponsorNameController, hintText: "Business Name", fieldName: "Business Name *"),
              const SizedBox(height: 12),
              InputField(controller: _sponsorEmailController, hintText: "Email Address", fieldName: "Email Address *", keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 12),
              InputField(controller: _sponsorPhoneController, hintText: "Phone Number (Optional)", fieldName: "Phone Number", keyboardType: TextInputType.phone),
              
              const SizedBox(height: 32),
              const Text("Ad Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ReallyColors.primaryOrange)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: InputField(controller: _zipCodeController, hintText: "e.g. 90210", fieldName: "Target Zip Code *", keyboardType: TextInputType.number)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InputField(
                      controller: _priceController,
                      hintText: "e.g. 99.00",
                      fieldName: "Monthly Price (\$) *",
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InputField(controller: _titleController, hintText: "Internal Title (e.g. Acme Realty Ad)", fieldName: "Ad Title *"),
              const SizedBox(height: 12),
              InputField(controller: _messageController, hintText: "Short message or slogan", fieldName: "Special Message"),
              const SizedBox(height: 12),
              InputField(controller: _urlController, hintText: "https://", fieldName: "Click URL", keyboardType: TextInputType.url),
              
              const SizedBox(height: 24),
              const Text("Banner / Logo Image *", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[400]!),
                    image: _imageFile != null ? DecorationImage(image: FileImage(_imageFile!), fit: BoxFit.cover) : null,
                  ),
                  child: _imageFile == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate, size: 40, color: Colors.grey[600]),
                            const SizedBox(height: 8),
                            Text("Tap to select image", style: TextStyle(color: Colors.grey[700])),
                          ],
                        )
                      : null,
                ),
              ),
              
              const SizedBox(height: 32),
              ActionButton(
                title: _isLoading ? "Processing..." : "Process Subscription Payment",
                onPressed: _isLoading ? () {} : _processAdSale,
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}


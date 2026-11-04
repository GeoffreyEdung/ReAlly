import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/screens/broker/others/home/profile_preview.dart';
import 'package:really/components/layout/desktop_container.dart';
import 'package:really/utils/text_validator.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/utils/location_service.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:really/services/auth_service.dart';
import 'package:intl/intl.dart';

class SignWranglerProfileScreen extends StatefulWidget {
  const SignWranglerProfileScreen({super.key});

  @override
  State<SignWranglerProfileScreen> createState() =>
      _SignWranglerProfileScreenState();
}

class _SignWranglerProfileScreenState extends State<SignWranglerProfileScreen> with WidgetsBindingObserver {
  FirebaseFirestore firestore = FirebaseFirestore.instance;
  FirebaseAuth auth = FirebaseAuth.instance;

  File? _image;
  String? photoURL;

  File? _driversLicenseImage;
  File? _insuranceImage;
  String? driversLicenseURL;
  String? insuranceDocURL;

  // Expiration dates for compliance tracking
  DateTime? _dlExpiryDate;
  DateTime? _insuranceExpiryDate;

  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController aboutController = TextEditingController();
  final TextEditingController vehicleTypeController = TextEditingController();
  final TextEditingController serviceAddressController = TextEditingController();
  final TextEditingController serviceRadiusController = TextEditingController();

  bool _stripeSetupComplete = false;
  bool _isLaunchingStripe = false;

  final _dateFormat = DateFormat('MM/dd/yyyy');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    fetchUserInfo();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    fullNameController.dispose();
    aboutController.dispose();
    vehicleTypeController.dispose();
    serviceAddressController.dispose();
    serviceRadiusController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isLaunchingStripe) {
      _isLaunchingStripe = false;
      _checkStripeStatus();
    }
  }

  Future<void> _checkStripeStatus() async {
    EasyLoading.show(status: 'Checking Stripe connection...');
    try {
      final result = await FirebaseFunctions.instance.httpsCallable('checkConnectStatus').call({});
      final isComplete = result.data['isSetupComplete'] as bool? ?? false;
      if (mounted) {
        setState(() {
          _stripeSetupComplete = isComplete;
        });
        if (isComplete) {
          EasyLoading.showSuccess("Stripe connected successfully!");
        } else {
          EasyLoading.showInfo("Stripe setup not complete yet.");
        }
      }
    } catch (e) {
      EasyLoading.showError("Failed to verify connection: $e");
    } finally {
      EasyLoading.dismiss();
    }
  }

  void fetchUserInfo() async {
    EasyLoading.show();
    try {
      var userInfo =
          (await firestore.collection("users").doc(auth.currentUser!.uid).get())
              .data();

      if (userInfo != null) {
        fullNameController.text = userInfo["fullName"] ?? "";
        aboutController.text = userInfo["about"] ?? "";
        vehicleTypeController.text = userInfo["vehicleType"] ?? "";
        photoURL = userInfo["photoURL"];
        driversLicenseURL = userInfo["driversLicenseURL"] ?? userInfo["driversLicense"];
        insuranceDocURL = userInfo["insuranceDocURL"];
        serviceAddressController.text = userInfo["serviceAddress"] ?? "";
        serviceRadiusController.text = userInfo["serviceRadius"]?.toString() ?? "25";
        _stripeSetupComplete = userInfo["stripeConnectSetupComplete"] ?? false;

        // Load saved expiration dates
        if (userInfo["dlExpiryDate"] != null) {
          _dlExpiryDate = (userInfo["dlExpiryDate"] as Timestamp).toDate();
        }
        if (userInfo["insuranceExpiryDate"] != null) {
          _insuranceExpiryDate = (userInfo["insuranceExpiryDate"] as Timestamp).toDate();
        }
      }

      if (mounted) setState(() {});
    } catch (e) {
      EasyLoading.showError("Failed to load profile: $e");
    } finally {
      EasyLoading.dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DesktopContainer(
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text("Profile settings", style: TextStyle(fontSize: 18)),
          leading: const BackButton(),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
            GestureDetector(
              onTap: _selectImage,
              child: _image != null
                  ? CircleAvatar(
                      radius: 50, backgroundImage: FileImage(_image!))
                  : ProfileImage(photoURL: photoURL, size: 100),
            ),
            const SizedBox(height: 30),
            InputField(
              controller: fullNameController,
              fieldName: 'Full Name',
            ),
            InputField(
              controller: aboutController,
              fieldName: 'About',
              maxLines: 3,
            ),
            const SizedBox(height: 10),
            InputField(
              controller: vehicleTypeController,
              fieldName: 'Vehicle Type (e.g. Ford F-150)',
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: const Text("Service Area & Distance",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            InputField(
              controller: serviceAddressController,
              hintText: "Enter your base city or zip code",
              fieldName: 'Service Base Address',
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Expanded(
                  child: InputField(
                    controller: serviceRadiusController,
                    hintText: "e.g. 25",
                    fieldName: 'Service Radius (Miles)',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(top: 25.0),
                  child: Text("miles", style: TextStyle(color: Colors.grey[600])),
                ),
              ],
            ),
            const SizedBox(height: 30),

            // Document Uploads
            Align(
              alignment: Alignment.centerLeft,
              child: const Text("Compliance Documents",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            _buildDocumentUpload(
              title: "Driver's License",
              imageFile: _driversLicenseImage,
              networkUrl: driversLicenseURL,
              onTap: () => _pickDocumentImage(true),
              expiryDate: _dlExpiryDate,
              onPickExpiry: () => _pickExpiryDate(isDriversLicense: true),
            ),
            const SizedBox(height: 15),
            _buildDocumentUpload(
              title: "Liability Insurance",
              imageFile: _insuranceImage,
              networkUrl: insuranceDocURL,
              onTap: () => _pickDocumentImage(false),
              expiryDate: _insuranceExpiryDate,
              onPickExpiry: () => _pickExpiryDate(isDriversLicense: false),
            ),

            const SizedBox(height: 30),
            ActionButton(
                title: "Confirm",
                onPressed: () {
                  saveProfile();
                }),
            const SizedBox(height: 20),
            ActionButton(
              title: "Preview Profile",
              onPressed: () {
                final userId = FirebaseAuth.instance.currentUser?.uid;
                if (userId != null) {
                  openNewScreen(context, ProfilePreviewScreen(freelancerId: userId));
                }
              },
            ),
            const SizedBox(height: 20),
            // Bank Info Section
            GestureDetector(
              onTap: _isLaunchingStripe ? null : _launchStripeOnboarding,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _stripeSetupComplete
                        ? Colors.green.withValues(alpha: 0.5)
                        : Colors.orange.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.account_balance,
                      color: _stripeSetupComplete ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Bank Account Details", style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            _stripeSetupComplete
                                ? "Active • Ready for payouts"
                                : "Action Required • Set up direct deposit",
                            style: TextStyle(
                              fontSize: 12,
                              color: _stripeSetupComplete ? Colors.green.shade700 : Colors.orange.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isLaunchingStripe)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
            Center(
              child: TextButton(
                onPressed: () => _showDeleteConfirmation(context),
                child: const Text(
                  "Delete Account",
                  style: TextStyle(color: Colors.red, fontSize: 13),
                ),
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _image = File(picked.path));
    }
  }

  Future<void> _pickDocumentImage(bool isDriversLicense) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        if (isDriversLicense) {
          _driversLicenseImage = File(picked.path);
        } else {
          _insuranceImage = File(picked.path);
        }
      });
    }
  }

  Future<void> _pickExpiryDate({required bool isDriversLicense}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isDriversLicense
          ? (_dlExpiryDate ?? now.add(const Duration(days: 365)))
          : (_insuranceExpiryDate ?? now.add(const Duration(days: 365))),
      firstDate: now,
      lastDate: DateTime(now.year + 20),
      helpText: isDriversLicense ? "Select DL Expiry Date" : "Select Insurance Expiry Date",
    );
    if (picked != null) {
      setState(() {
        if (isDriversLicense) {
          _dlExpiryDate = picked;
        } else {
          _insuranceExpiryDate = picked;
        }
      });
    }
  }

  Widget _buildDocumentUpload({
    required String title,
    required File? imageFile,
    required String? networkUrl,
    required VoidCallback onTap,
    required DateTime? expiryDate,
    required VoidCallback onPickExpiry,
  }) {
    final isExpired = expiryDate != null && expiryDate.isBefore(DateTime.now());
    final isExpiringSoon = expiryDate != null &&
        !isExpired &&
        expiryDate.isBefore(DateTime.now().add(const Duration(days: 30)));

    Color expiryColor = Colors.green.shade700;
    if (isExpired) {
      expiryColor = Colors.red;
    } else if (isExpiringSoon) {
      expiryColor = Colors.orange.shade700;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
            ),
            child: imageFile != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(imageFile, fit: BoxFit.cover),
                  )
                : (networkUrl != null && networkUrl.isNotEmpty)
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: networkUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (context, url, error) => const Center(
                            child: Icon(Icons.broken_image, color: Colors.grey),
                          ),
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.upload_file, size: 40, color: Colors.grey.shade600),
                          const SizedBox(height: 8),
                          Text(
                            'Tap to upload $title',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
          ),
        ),
        const SizedBox(height: 8),
        // Expiry date picker row
        GestureDetector(
          onTap: onPickExpiry,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isExpired
                    ? Colors.red.withValues(alpha: 0.5)
                    : isExpiringSoon
                        ? Colors.orange.withValues(alpha: 0.5)
                        : Colors.grey.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: expiryDate == null ? Colors.grey : expiryColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    expiryDate == null
                        ? "Tap to set expiration date"
                        : "Expires: ${_dateFormat.format(expiryDate)}${isExpired ? ' (EXPIRED)' : isExpiringSoon ? ' (Expiring Soon)' : ''}",
                    style: TextStyle(
                      fontSize: 13,
                      color: expiryDate == null ? Colors.grey.shade500 : expiryColor,
                      fontWeight: expiryDate == null ? FontWeight.normal : FontWeight.w500,
                    ),
                  ),
                ),
                Icon(Icons.edit, size: 14, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _launchStripeOnboarding() async {
    setState(() => _isLaunchingStripe = true);
    EasyLoading.show(status: 'Preparing secure link...');
    try {
      final functions = FirebaseFunctions.instance;
      final result = await functions.httpsCallable('createConnectOnboardingLink').call({});
      final urlStr = result.data['url'] as String?;

      if (urlStr != null) {
        final url = Uri.parse(urlStr);
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        } else {
          if (mounted) setState(() => _isLaunchingStripe = false);
          EasyLoading.showError("Could not open link");
        }
      } else {
        if (mounted) setState(() => _isLaunchingStripe = false);
        EasyLoading.showError("Failed to generate link");
      }
    } catch (e) {
      if (mounted) setState(() => _isLaunchingStripe = false);
      EasyLoading.showError("Error: $e");
    } finally {
      EasyLoading.dismiss();
    }
  }

  void saveProfile() async {
    EasyLoading.show();

    if (isInValid(fullNameController) || isInValid(serviceAddressController)) {
      EasyLoading.showError("Please complete required fields");
      return;
    }

    // Enforce expiry dates are set before saving
    if (_dlExpiryDate == null) {
      EasyLoading.showError("Please set your Driver's License expiration date");
      return;
    }
    if (_insuranceExpiryDate == null) {
      EasyLoading.showError("Please set your Liability Insurance expiration date");
      return;
    }

    final userId = auth.currentUser!.uid;

    try {
      if (_image != null) {
        final profileRef = FirebaseStorage.instance
            .ref()
            .child("users")
            .child(userId)
            .child("profile.jpg");

        await profileRef.putFile(_image!);
        photoURL = await profileRef.getDownloadURL();
      }

      if (_driversLicenseImage != null) {
        final dlRef = FirebaseStorage.instance
            .ref()
            .child("users")
            .child(userId)
            .child("drivers_license_${DateTime.now().millisecondsSinceEpoch}.jpg");
        await dlRef.putFile(_driversLicenseImage!);
        driversLicenseURL = await dlRef.getDownloadURL();
      }

      if (_insuranceImage != null) {
        final insRef = FirebaseStorage.instance
            .ref()
            .child("users")
            .child(userId)
            .child("insurance_${DateTime.now().millisecondsSinceEpoch}.jpg");
        await insRef.putFile(_insuranceImage!);
        insuranceDocURL = await insRef.getDownloadURL();
      }

      GeoPoint? serviceLocation;
      String? geohash;
      final locationService = LocationService();
      serviceLocation = await locationService.getCoordinatesFromAddress(serviceAddressController.text);
      if (serviceLocation != null) {
        geohash = locationService.getGeohash(serviceLocation.latitude, serviceLocation.longitude);
      }

      await firestore.collection("users").doc(userId).update(Sanitizer.sanitizeMap({
        "fullName": fullNameController.text,
        "about": aboutController.text,
        "vehicleType": vehicleTypeController.text.trim(),
        "photoURL": photoURL,
        "driversLicenseURL": driversLicenseURL,
        "insuranceDocURL": insuranceDocURL,
        "dlExpiryDate": _dlExpiryDate != null ? Timestamp.fromDate(_dlExpiryDate!) : null,
        "insuranceExpiryDate": _insuranceExpiryDate != null ? Timestamp.fromDate(_insuranceExpiryDate!) : null,
        "serviceAddress": serviceAddressController.text,
        "serviceRadius": double.tryParse(serviceRadiusController.text) ?? 25.0,
        "serviceLocation": serviceLocation,
        "geohash": geohash,
      }));

      EasyLoading.showSuccess("Your information has been updated");
      setState(() {
        _image = null;
        _driversLicenseImage = null;
        _insuranceImage = null;
      });
    } catch (e) {
      EasyLoading.showError("Upload failed: $e");
    } finally {
      EasyLoading.dismiss();
    }
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Account?"),
        content: const Text(
          "This action is permanent and will delete all your profile and portfolio data. This cannot be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await AuthService().deleteAccount();
              if (success && mounted) {
                // Done
              }
            },
            child: const Text("Delete permanently", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

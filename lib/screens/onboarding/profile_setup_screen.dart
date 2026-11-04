import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/utils/functions.dart';
import 'package:really/screens/onboarding/compliance_screen.dart';
import 'package:really/components/constants/compliance_agreements.dart';
import 'package:really/components/layout/desktop_container.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/utils/really_colors.dart';
import 'package:provider/provider.dart';
import 'package:really/utils/app_provider.dart';

class ProfileSetupScreen extends StatefulWidget {
  final UserType userType;
  const ProfileSetupScreen({super.key, required this.userType});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  File? _image;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _brokerageController = TextEditingController();
  final TextEditingController _licenseController = TextEditingController();
  final TextEditingController _aboutController = TextEditingController();
  
  // Wrangler specific
  final TextEditingController _vehicleMakeController = TextEditingController();
  final TextEditingController _licensePlateController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadExistingProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _brokerageController.dispose();
    _licenseController.dispose();
    _aboutController.dispose();
    _vehicleMakeController.dispose();
    _licensePlateController.dispose();
    super.dispose();
  }

  void _loadExistingProfile() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && mounted) {
        final existing = (doc.data()?['fullName'] ?? '').toString().trim();
        final existingPhone = (doc.data()?['phone'] ?? '').toString().trim();
        setState(() {
          if (existing.isNotEmpty && existing != 'ReAlly Member' && existing != 'User') {
            _nameController.text = existing;
          }
          if (existingPhone.isNotEmpty) {
            _phoneController.text = existingPhone;
          }
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    bool isBroker = widget.userType == UserType.broker;
    bool isWrangler = widget.userType == UserType.signWrangler;

    return DesktopContainer(
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Complete Your Profile"),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  "Final Step!",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  "To maintain a professional and safe network, we require all members to have an identifiable profile photo and valid professional details.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                const SizedBox(height: 40),

                // Profile Photo Picker
                GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 65,
                        backgroundColor: ReallyColors.lightGray4,
                        backgroundImage:
                            _image != null ? FileImage(_image!) : null,
                        child: _image == null
                            ? const Icon(Icons.person_add_alt_1,
                                size: 50, color: Colors.grey)
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          radius: 18,
                          child: const Icon(Icons.camera_alt,
                              size: 18, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isWrangler ? "Tap to upload a clear selfie (Required for Verification)" : "Tap to upload photo (Required)",
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)
                ),

                const SizedBox(height: 30),

                InputField(
                  controller: _nameController,
                  fieldName: "Full Name",
                  hintText: "Enter your full name",
                ),

                InputField(
                  controller: _phoneController,
                  fieldName: "Phone Number (Private)",
                  hintText: "(555) 000-0000",
                  keyboardType: TextInputType.phone,
                ),

                if (isBroker) ...[
                  InputField(
                    controller: _brokerageController,
                    fieldName: "Brokerage Name",
                    hintText: "Enter your real estate brokerage",
                  ),
                  InputField(
                    controller: _licenseController,
                    fieldName: "Real Estate License #",
                    hintText: "Your official license number",
                  ),
                ],

                if (isWrangler) ...[
                  InputField(
                    controller: _vehicleMakeController,
                    fieldName: "Vehicle Make & Model",
                    hintText: "e.g. Ford F-150",
                  ),
                  InputField(
                    controller: _licensePlateController,
                    fieldName: "License Plate Number",
                    hintText: "Your vehicle's license plate",
                  ),
                ],

                InputField(
                  controller: _aboutController,
                  fieldName: "About (Brief Bio)",
                  hintText: "Tell us a bit about your experience...",
                  maxLines: 3,
                ),

                const SizedBox(height: 40),

                ActionButton(
                  title: "Confirm & Continue",
                  onPressed: _submitProfile,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  void _submitProfile() async {
    final String enteredName = _nameController.text.trim();
    if (enteredName.isEmpty) {
      EasyLoading.showError("Please enter your full name");
      return;
    }

    final String enteredPhone = _phoneController.text.trim();
    final String cleanPhone = enteredPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.length < 10) {
      EasyLoading.showError("A valid 10-digit phone number is required");
      return;
    }

    // 1. Validation
    if (_image == null) {
      EasyLoading.showError("A profile photo is required");
      return;
    }

    if (widget.userType == UserType.broker) {
      if (_brokerageController.text.trim().isEmpty ||
          _licenseController.text.trim().isEmpty) {
        EasyLoading.showError("Brokerage name and license are required");
        return;
      }
    }

    if (widget.userType == UserType.signWrangler) {
      if (_vehicleMakeController.text.trim().isEmpty ||
          _licensePlateController.text.trim().isEmpty) {
        EasyLoading.showError("Vehicle details are required for Wranglers");
        return;
      }
    }

    EasyLoading.show(status: "Finalizing profile...");

    try {
      final userId = _auth.currentUser!.uid;
      String? photoURL;

      // 2. Upload Photo
      final ref = FirebaseStorage.instance
          .ref()
          .child('users')
          .child(userId)
          .child('profile_main.jpg');

      await ref.putFile(_image!);
      photoURL = await ref.getDownloadURL();

      // 3. Update User Document
      final profileData = {
        'fullName': enteredName,
        'phone': enteredPhone,
        'photoURL': photoURL,
        'about': _aboutController.text.trim(),
        'profileCompleted': true,
      };

      if (widget.userType == UserType.broker) {
        profileData['brokerageName'] = _brokerageController.text.trim();
        profileData['licenseNumber'] = _licenseController.text.trim();
      }

      if (widget.userType == UserType.signWrangler) {
        profileData['vehicleMake'] = _vehicleMakeController.text.trim();
        profileData['licensePlate'] = _licensePlateController.text.trim();
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .update(Sanitizer.sanitizeMap(profileData));

      if (mounted) {
        context.read<AppProvider>().setUserName(enteredName);
      }

      EasyLoading.dismiss();

      // 4. Navigate to Compliance
      if (!mounted) return;

      // Determine if documents are required for the next screen (Wranglers only)
      bool needsDocs = widget.userType == UserType.signWrangler;

      openNewScreen(
          context,
          ComplianceScreen(
            agreementText: ComplianceAgreements.getForType(widget.userType),
            userType: widget.userType,
            requiresDocuments: needsDocs,
          ));
    } catch (e, stack) {
      FirebaseCrashlytics.instance
          .recordError(e, stack, reason: 'Profile Setup Failure');
      EasyLoading.showError("Unable to save profile details. Please try again.");
    }
  }
}

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:image_picker/image_picker.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/services/auth_service.dart';
import 'package:really/components/layout/desktop_container.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/utils/text_validator.dart';

class AgentsProfileScreen extends StatefulWidget {
  const AgentsProfileScreen({super.key});

  @override
  State<AgentsProfileScreen> createState() => _AgentsProfileScreenState();
}

class _AgentsProfileScreenState extends State<AgentsProfileScreen> {
  FirebaseFirestore firestore = FirebaseFirestore.instance;
  FirebaseAuth auth = FirebaseAuth.instance;

  final _formKey = GlobalKey<FormState>();
  late TextEditingController fullNameController = TextEditingController();
  late TextEditingController emailController = TextEditingController();
  late TextEditingController addressController = TextEditingController();
  late TextEditingController phoneController = TextEditingController();
  late TextEditingController brokerageNameController = TextEditingController();
  late TextEditingController licenseNumberController = TextEditingController();

  File? _image;
  String? photoURL;

  @override
  void initState() {
    super.initState();
    fetchUserInfo();
  }

  void fetchUserInfo() async {
    EasyLoading.show();
    try {
      var userInfo =
          (await firestore.collection("users").doc(auth.currentUser!.uid).get())
              .data();
      if (userInfo != null) {
        fullNameController.text = userInfo["fullName"] ?? "";
        emailController.text = userInfo["email"] ?? "";
        addressController.text = userInfo["address"] ?? "";
        phoneController.text = userInfo["phone"] ?? "";
        brokerageNameController.text = userInfo["brokerageName"] ?? "";
        licenseNumberController.text = userInfo["licenseNumber"] ?? "";
        photoURL = userInfo["photoURL"];
      }
      if (mounted) setState(() {});
    } catch (e) {
      EasyLoading.showError("Failed to load profile: $e");
    } finally {
      EasyLoading.dismiss();
    }
  }

  @override
  void dispose() {
    fullNameController.dispose();
    emailController.dispose();
    addressController.dispose();
    phoneController.dispose();
    brokerageNameController.dispose();
    licenseNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DesktopContainer(
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Profile Settings", style: TextStyle(fontSize: 18)),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                const SizedBox(height: 20),
                Center(child: _buildProfilePhoto()),
                const SizedBox(height: 30),
                InputField(
                  controller: fullNameController,
                  fieldName: 'Full Name',
                ),
                InputField(
                  readOnly: true,
                  controller: emailController,
                  fieldName: 'Email',
                  validator: (_) => null,
                ),
                InputField(
                  controller: addressController,
                  fieldName: 'Address',
                ),
                InputField(
                  controller: phoneController,
                  fieldName: 'Phone',
                  keyboardType: TextInputType.phone,
                ),
                InputField(
                  controller: brokerageNameController,
                  fieldName: 'Brokerage Name',
                ),
                InputField(
                  controller: licenseNumberController,
                  fieldName: 'Real Estate License #',
                ),
                const SizedBox(height: 30),
                const SizedBox(height: 20),
                Center(
                  child: TextButton(
                    onPressed: () => _showDeleteConfirmation(context),
                    child: const Text(
                      "Delete Account",
                      style: TextStyle(color: Colors.red, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Center(
                  child: ActionButton(
                    title: "Confirm",
                    onPressed: () {
                      saveProfile();
                    },
                  ),
                ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfilePhoto() {
    return GestureDetector(
      onTap: () async {
        await selectImage();
      },
      child: _image != null
          ? CircleAvatar(
              radius: 50,
              backgroundImage: FileImage(_image!),
            )
          : ProfileImage(
              photoURL: photoURL,
              size: 80,
            ),
    );
  }

  Future<void> selectImage() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      setState(() {
        _image = File(picked.path);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to pick image")),
      );
    }
  }

  void saveProfile() async {
    EasyLoading.show();

    if (isInValid(fullNameController) ||
        isInValid(emailController) ||
        isInValid(addressController) ||
        isInValid(phoneController)) {
      EasyLoading.showError("Please complete all fields");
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

      await firestore.collection("users").doc(userId).update(Sanitizer.sanitizeMap({
        "fullName": fullNameController.text,
        "email": emailController.text.toLowerCase(),
        "address": addressController.text,
        "phone": phoneController.text,
        "brokerageName": brokerageNameController.text.trim(),
        "licenseNumber": licenseNumberController.text.trim(),
        "photoURL": photoURL,
      }));

      EasyLoading.showSuccess("Your information has been updated");
      setState(() {
        _image = null;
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
          "This action is permanent and will delete all your profile data. This cannot be undone.",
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
                // AuthService already handles EasyLoading success/error
                // No need for extra feedback here
              }
            },
            child: const Text("Delete permanently", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

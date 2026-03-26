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

  File? _image;
  String? photoURL;

  @override
  void initState() {
    super.initState();
    fetchUserInfo();
  }

  void fetchUserInfo() async {
    EasyLoading.show();
    var userInfo =
        (await firestore.collection("users").doc(auth.currentUser!.uid).get())
            .data();
    EasyLoading.dismiss();
    fullNameController.text = userInfo!["fullName"] ?? "";
    emailController.text = userInfo["email"] ?? "";
    addressController.text = userInfo["address"] ?? "";
    phoneController.text = userInfo["phone"] ?? "";
    photoURL = userInfo["photoURL"];
    setState(() {});
  }

  @override
  void dispose() {
    fullNameController.dispose();
    emailController.dispose();
    addressController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        "photoURL": photoURL,
      }));

      EasyLoading.showSuccess("Your information has been updated");
      setState(() {
        _image = null;
      });
    } catch (e) {
      EasyLoading.showError("Upload failed. Check storage configuration");
    }
  }
}

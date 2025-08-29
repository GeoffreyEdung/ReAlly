import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:image_picker/image_picker.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/primary/profile_image.dart';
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

  File? _image;
  String? photoURL = null; // Placeholder for ProfileImage widget
  // String _finalPhoneNumber = '';
  // String _currentCountryCode = 'NG';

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
    if (userInfo == null) {
      EasyLoading.dismiss();
      return;
    }

    EasyLoading.dismiss();
    fullNameController.text = userInfo["fullName"];
    emailController.text = userInfo["email"];
  }

  @override
  void dispose() {
    fullNameController.dispose();
    emailController.dispose();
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
                  // validator: (value) {
                  //   if (value == null || value.trim().isEmpty) {
                  //     return "Name is required";
                  //   }
                  //   return null;
                  // },
                ),
                InputField(
                  readOnly: true,
                  controller: emailController,
                  fieldName: 'Email',
                  validator: (_) => null,
                ),
                // const Text(
                //   "Phone number",
                //   style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                // ),
                // const SizedBox(height: 5),
                // IntlPhoneField(
                //   initialCountryCode: _currentCountryCode,
                //   decoration: InputDecoration(
                //     hintStyle: const TextStyle(
                //       fontSize: 14,
                //       color: ReallyColors.softBlueGrey,
                //     ),
                //     filled: true,
                //     fillColor: ReallyColors.lightGray4,
                //     contentPadding: const EdgeInsets.symmetric(
                //         horizontal: 10, vertical: 10),
                //     border: OutlineInputBorder(
                //       borderRadius: BorderRadius.circular(16),
                //       borderSide: BorderSide.none,
                //     ),
                //     enabledBorder: OutlineInputBorder(
                //       borderRadius: BorderRadius.circular(16),
                //       borderSide: const BorderSide(
                //         color: ReallyColors.deepBlue,
                //         width: 0.5,
                //       ),
                //     ),
                //     focusedBorder: const OutlineInputBorder(
                //       borderRadius: BorderRadius.all(Radius.circular(16)),
                //       borderSide: BorderSide(
                //         color: ReallyColors.deepBlue,
                //         width: 1,
                //       ),
                //     ),
                //   ),
                //   inputFormatters: [
                //     FilteringTextInputFormatter.digitsOnly,
                //   ],
                //   onChanged: (phone) {
                //     setState(() {
                //       _finalPhoneNumber = phone.completeNumber;
                //       _currentCountryCode = phone.countryISOCode;
                //     });
                //   },
                // ),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to pick image")),
      );
    }
  }

  void saveProfile() async {
    EasyLoading.show();

    if (isInValid(fullNameController) || isInValid(emailController)
        // || _finalPhoneNumber == ""
        ) {
      EasyLoading.showError("Please complete all fields");
      return;
    }
    await firestore
        .collection("users")
        .doc(FirebaseAuth.instance.currentUser!.uid)
        .update({
      "fullName": fullNameController.text,
      "email": emailController.text,
      // "phoneNumber": _finalPhoneNumber,
    });
    EasyLoading.showSuccess("Your information has been updated");
  }
}

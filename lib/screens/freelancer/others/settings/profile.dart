import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:image_picker/image_picker.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/primary/input_field2.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/text_validator.dart';

class PhotographerProfileScreen extends StatefulWidget {
  const PhotographerProfileScreen({super.key});

  @override
  State<PhotographerProfileScreen> createState() =>
      _PhotographerProfileScreenState();
}

class _PhotographerProfileScreenState extends State<PhotographerProfileScreen> {
  FirebaseFirestore firestore = FirebaseFirestore.instance;
  FirebaseAuth auth = FirebaseAuth.instance;

  File? _image;
  String? photoURL;

  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController aboutController = TextEditingController();
  final TextEditingController priceController = TextEditingController();

  final List<String> serviceTags = [
    'Photographer',
    'Installer',
  ];
  final List<String> selectedTags = [];

  // final List<File> portfolioImages = [];

  @override
  void initState() {
    // TODO: implement initState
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

    fullNameController.text = userInfo["fullName"];
    aboutController.text = userInfo["about"];
    priceController.text = userInfo["servicePrice"];
    selectedTags.addAll(List<String>.from(userInfo["serviceTags"] ?? []));
    EasyLoading.dismiss();

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text("Profile settings",
            style: TextStyle(fontSize: 18, color: Colors.black)),
        leading: const BackButton(color: Colors.black),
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
            Align(
              alignment: Alignment.centerLeft,
              child: const Text("Service tag",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 20,
              children: serviceTags.map((tag) {
                final isSelected = selectedTags.contains(tag);
                return ChoiceChip(
                  backgroundColor: ReallyColors.softBlueGrey2,
                  label: Text(tag),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        selectedTags.add(tag);
                      } else {
                        selectedTags.remove(tag);
                      }
                    });
                  },
                  selectedColor: ReallyColors.softBlueGrey,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Service Price
            Align(
              alignment: Alignment.centerLeft,
              child: const Text("Service price",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  height: 50,
                  width: 50,
                  decoration: BoxDecoration(
                    border: Border.all(color: ReallyColors.deepBlue2),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(8),
                      bottomLeft: Radius.circular(8),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Text("\$",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: TextField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.only(
                          topRight: Radius.circular(8),
                          bottomRight: Radius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),

            // // Portfolio Images
            // Align(
            //   alignment: Alignment.centerLeft,
            //   child: const Text("Portfolio Images",
            //       style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            // ),
            // const SizedBox(height: 15),
            // Wrap(
            //   spacing: 10,
            //   runSpacing: 10,
            //   children: [
            //     ...portfolioImages.map((img) => ClipRRect(
            //           borderRadius: BorderRadius.circular(6),
            //           child: Image.file(img,
            //               width: 80, height: 80, fit: BoxFit.cover),
            //         )),
            //     GestureDetector(
            //       onTap: _addPortfolioImage,
            //       child: Container(
            //         width: 80,
            //         height: 80,
            //         decoration: BoxDecoration(
            //           color: ReallyColors.lightGray4,
            //           borderRadius: BorderRadius.circular(6),
            //         ),
            //         child: const Icon(Icons.add, size: 30, color: Colors.grey),
            //       ),
            //     ),
            //   ],
            // ),

            const SizedBox(height: 30),
            ActionButton(
                title: "Confirm",
                onPressed: () {
                  saveProfile();
                }),
          ],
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

  // Future<void> _addPortfolioImage() async {
  //   final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
  //   if (picked != null) {
  //     setState(() => portfolioImages.add(File(picked.path)));
  //   }
  // }

  void saveProfile() async {
    EasyLoading.show();
    if (isInValid(fullNameController) ||
        isInValid(aboutController) ||
        isInValid(priceController)) {
      EasyLoading.showError("Please complete all fields");
      return;
    }

    await firestore.collection("users").doc(auth.currentUser!.uid).update({
      "fullName": fullNameController.text,
      "about": aboutController.text,
      "servicePrice": priceController.text,
      "serviceTags": selectedTags.isEmpty
          ? FieldValue.delete()
          : FieldValue.arrayUnion(selectedTags)
    });

    EasyLoading.showSuccess("Your information has been updated");
  }
}

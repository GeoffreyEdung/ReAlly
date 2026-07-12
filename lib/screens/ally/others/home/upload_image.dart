import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class UploadImageScreen extends StatefulWidget {
  const UploadImageScreen({super.key});

  @override
  State<UploadImageScreen> createState() => _UploadImageScreenState();
}

class _UploadImageScreenState extends State<UploadImageScreen> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final FirebaseStorage storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();
  final List<File> _selectedImages = [];
  bool _isPicking = false;
  bool _isUploading = false;

  Future<void> pickImages() async {
    if (_isPicking) return;
    
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: ReallyColors.deepBlue),
                title: const Text('Take a Photo'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickImageSource(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: ReallyColors.deepBlue),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickImageSource(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImageSource(ImageSource source) async {
    if (_isPicking) return;
    _isPicking = true;
    try {
      if (source == ImageSource.camera) {
        final pickedFile = await _picker.pickImage(source: source, imageQuality: 70);
        if (pickedFile != null && mounted) {
          setState(() {
            _selectedImages.add(File(pickedFile.path));
          });
        }
      } else {
        final pickedFiles = await _picker.pickMultiImage(imageQuality: 70);
        if (mounted) {
          setState(() {
            _selectedImages.addAll(pickedFiles.map((xfile) => File(xfile.path)));
          });
        }
      }
    } finally {
      _isPicking = false;
    }
  }

  Future<void> uploadImages(AppProvider provider) async {
    if (_isUploading) return;
    _isUploading = true;

    if (_selectedImages.isEmpty) {
      EasyLoading.showError("Please select images first");
      _isUploading = false;
      return;
    }

    EasyLoading.show(status: "Uploading...");
    List<String> uploadedUrls = [];

    try {
      for (var file in _selectedImages) {
        final ref = storage.ref(
            "job_uploads/${provider.bookingId}/${DateTime.now().millisecondsSinceEpoch}.jpg");
        await ref.putFile(file);
        uploadedUrls.add(await ref.getDownloadURL());
      }

      // UPDATE DATABASE & NOTIFY BROKER
      final bookingDoc =
          await firestore.collection("bookings").doc(provider.bookingId).get();
      if (bookingDoc.exists) {
        await firestore.collection("bookings").doc(provider.bookingId).update({
          'jobProofs': FieldValue.arrayUnion(uploadedUrls),
          'status': 'Pending Approval',
        });
        
        final bookingData = bookingDoc.data() as Map<String, dynamic>;
        if (bookingData['agentId'] != null) {
        await sendNotification(
          userId: bookingData['agentId'],
          title: "Job Under Review",
          message:
              "The Ally has uploaded images for your job at ${bookingData['serviceAddress']}. Please review them.",
          type: "review",
          bookingId: provider.bookingId,
        );
      }
    }

      EasyLoading.dismiss();

      if (!mounted) return;

      showSuccessDialog(
        context: context,
        successMessage:
            "Your submissions are under review and will be approved by the agent",
        onTap: () => openAllyBottomTabsScreen(context),
      );
    } catch (e) {
      EasyLoading.showError("Upload failed. Try again.");
    } finally {
      _isUploading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text("Upload image", style: TextStyle(fontSize: 18)),
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: Column(
          children: [
            GestureDetector(
              onTap: pickImages,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border.all(color: ReallyColors.softBlueGrey),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: _selectedImages.isEmpty
                    ? const Center(
                        child: Text(
                          "Tap to select images",
                          style: TextStyle(
                              color: ReallyColors.deepBlue,
                              fontWeight: FontWeight.bold),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(10),
                        itemCount: _selectedImages.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemBuilder: (_, i) => ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child:
                              Image.file(_selectedImages[i], fit: BoxFit.cover),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 40),
            ActionButton(
              title: "Upload images",
              onPressed: () => uploadImages(provider),
            ),
          ],
        ),
      ),
    );
  }
}

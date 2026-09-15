import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  final String bookingId;
  final bool isPickupStep;
  const UploadImageScreen({super.key, required this.bookingId, this.isPickupStep = false});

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

    if (widget.isPickupStep && _selectedImages.isEmpty) {
      EasyLoading.showError("Please select at least 1 photo of the picked up sign");
      _isUploading = false;
      return;
    } else if (!widget.isPickupStep && _selectedImages.length < 2) {
      EasyLoading.showError("Please select at least 2 photos (sign & house)");
      _isUploading = false;
      return;
    }

    EasyLoading.show(status: "Uploading...");
    List<String> uploadedUrls = [];
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      EasyLoading.showError("Not logged in");
      _isUploading = false;
      return;
    }

    try {
      for (var file in _selectedImages) {
        final ref = storage.ref(
            "job_uploads/${currentUser.uid}/${widget.bookingId}/${DateTime.now().millisecondsSinceEpoch}.jpg");
        await ref.putFile(file);
        uploadedUrls.add(await ref.getDownloadURL());
      }

      // SAVE TO DATABASE & NOTIFY BROKER
      final firestore = FirebaseFirestore.instance;
      final signJobDoc =
          await firestore.collection("signJobs").doc(widget.bookingId).get();

      if (signJobDoc.exists) {
        if (widget.isPickupStep) {
          await firestore.collection("signJobs").doc(widget.bookingId).update({
            'pickupProofs': FieldValue.arrayUnion(uploadedUrls),
            'status': 'Sign Picked Up',
          });
        } else {
          await firestore.collection("signJobs").doc(widget.bookingId).update({
            'jobProofs': FieldValue.arrayUnion(uploadedUrls),
            'status': 'Pending Approval',
          });
        }

        // Notify Broker
        final data = signJobDoc.data();
        if (data != null && data['brokerId'] != null) {
          await sendNotification(
            userId: data['brokerId'],
            title: widget.isPickupStep ? "Sign Picked Up" : "Work Submitted",
            message: widget.isPickupStep 
                ? "A Wrangler has picked up the sign."
                : "A Wrangler submitted photos for your sign install/removal.",
            type: "work_submitted",
            bookingId: widget.bookingId,
            collection: "signJobs",
          );
        }
      }

      EasyLoading.dismiss();

      if (!mounted) return;

      showSuccessDialog(
        context: context,
        successMessage: widget.isPickupStep
            ? "Pickup photo submitted successfully!"
            : "Your submissions are under review and will be approved by the broker",
        onTap: () => openSignWranglerBottomTabsScreen(context),
      );
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Upload failed: $e", duration: const Duration(seconds: 4));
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
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: ReallyColors.primaryOrange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ReallyColors.primaryOrange.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: ReallyColors.primaryOrange),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.isPickupStep
                          ? "Please upload 1 photo of the sign at the pickup location."
                          : "Please upload at least 2 photos:\n1. A photo of the installed sign.\n2. A photo of the house/address.",
                      style: const TextStyle(
                        fontSize: 14,
                        color: ReallyColors.deepBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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

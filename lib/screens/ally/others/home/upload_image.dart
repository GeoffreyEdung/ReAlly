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
import 'package:really/components/primary/input_field2.dart';

class UploadImageScreen extends StatefulWidget {
  final String bookingId;
  final int step;
  const UploadImageScreen({super.key, required this.bookingId, this.step = 1});

  @override
  State<UploadImageScreen> createState() => _UploadImageScreenState();
}

class _UploadImageScreenState extends State<UploadImageScreen> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final FirebaseStorage storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();
  final List<File> _selectedImages = [];
  final TextEditingController _messageController = TextEditingController();
  bool _isPicking = false;
  bool _isUploading = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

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

    if (_selectedImages.isEmpty && _messageController.text.trim().isEmpty) {
      EasyLoading.showError("Please attach images or a link/message to submit.");
      _isUploading = false;
      return;
    }

    EasyLoading.show(status: "Submitting...");
    List<String> uploadedUrls = [];

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) throw Exception("User not logged in");

      final uploadTasks = _selectedImages.map((file) async {
        final uniqueId = DateTime.now().microsecondsSinceEpoch.toString() + '_' + file.path.split('/').last;
        final ref = storage.ref("job_uploads/${currentUser.uid}/${widget.bookingId}/$uniqueId.jpg");
        await ref.putFile(file);
        return await ref.getDownloadURL();
      });
      uploadedUrls = await Future.wait(uploadTasks);

      // UPDATE DATABASE & NOTIFY BROKER
      final bookingDoc =
          await firestore.collection("bookings").doc(widget.bookingId).get();
      if (bookingDoc.exists) {
        final bookingData = bookingDoc.data() as Map<String, dynamic>;
        bool isSignJob = bookingData['freelancerType'] == 'signWrangler' || bookingData['freelancerType'] == 'sign';
        
        String nextStatus = 'Pending Approval';
        if (isSignJob && widget.step == 1) {
          nextStatus = 'Sign Picked Up';
        }

        await firestore.collection("bookings").doc(widget.bookingId).update({
          if (uploadedUrls.isNotEmpty) 'jobProofs': FieldValue.arrayUnion(uploadedUrls),
          if (_messageController.text.trim().isNotEmpty) 'completionMessage': _messageController.text.trim(),
          'status': nextStatus,
        });
        
        if (bookingData['agentId'] != null) {
          if (nextStatus == 'Pending Approval') {
            await sendNotification(
              userId: bookingData['agentId'],
              title: "Work Submitted for Review",
              message:
                  "The Ally has submitted the agreed upon work for your job at ${bookingData['serviceAddress']}. Please review to release funds.",
              type: "review",
              bookingId: widget.bookingId,
              collection: "bookings",
            );
          } else {
            // Sign Picked Up notification
            await sendNotification(
              userId: bookingData['agentId'],
              title: "Sign Picked Up",
              message: "The Wrangler has picked up the sign for ${bookingData['serviceAddress']}.",
              type: "review",
              bookingId: widget.bookingId,
              collection: "bookings",
            );
          }
        }
      } else {
        EasyLoading.dismiss();
        EasyLoading.showError("Booking not found. Please contact support.");
        _isUploading = false;
        return;
      }

      EasyLoading.dismiss();

      if (!mounted) return;

      showSuccessDialog(
        context: context,
        successMessage: widget.step == 1 && (bookingDoc.data() as Map<String, dynamic>)['freelancerType'] == 'signWrangler'
            ? "Sign pickup confirmed. Please proceed to installation."
            : "Work successfully submitted. Awaiting broker approval to release funds.",
        onTap: () => openAllyBottomTabsScreen(context),
      );
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Submission failed: ${e.toString()}", duration: const Duration(seconds: 5));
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
        title: const Text("Submit Completed Work", style: TextStyle(fontSize: 18)),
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
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.cloud_upload_outlined, size: 40, color: ReallyColors.deepBlue),
                            SizedBox(height: 10),
                            Text(
                              "Tap to upload proof/photos (Optional)",
                              style: TextStyle(
                                  color: ReallyColors.deepBlue,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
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
            const SizedBox(height: 20),
            InputField2(
              label: "Submission Note / Link",
              hintText: "Add a Dropbox link or note about the work",
              controller: _messageController,
              maxLines: 4,
            ),
            const SizedBox(height: 40),
            ActionButton(
              title: "Submit Work to Broker",
              onPressed: () => uploadImages(provider),
            ),
          ],
        ),
      ),
    );
  }
}

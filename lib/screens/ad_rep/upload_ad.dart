import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/layout/desktop_container.dart';
import 'package:really/utils/sanitizer.dart';

class UploadAdScreen extends StatefulWidget {
  const UploadAdScreen({super.key});

  @override
  State<UploadAdScreen> createState() => _UploadAdScreenState();
}

class _UploadAdScreenState extends State<UploadAdScreen> {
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

  Future<void> _uploadAd() async {
    if (_imageFile == null) {
      EasyLoading.showError("Please select a banner image.");
      return;
    }

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      EasyLoading.showError("Please enter an ad title for internal tracking.");
      return;
    }
    if (title.length < 3) {
      EasyLoading.showError("Ad title must be at least 3 characters long.");
      return;
    }

    final url = _urlController.text.trim();
    if (url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
        EasyLoading.showError(
            "Please enter a valid destination URL (e.g., https://example.com).");
        return;
      }
      if (uri.scheme != 'http' && uri.scheme != 'https') {
        EasyLoading.showError(
            "Destination URL must start with http:// or https://");
        return;
      }
    }

    setState(() => _isLoading = true);
    EasyLoading.show(status: 'Uploading Ad...');

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      // Upload Image to Storage
      final ref = FirebaseStorage.instance.ref().child(
          'ads/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg');

      await ref.putFile(_imageFile!);
      final imageUrl = await ref.getDownloadURL();

      // Save metadata to Firestore (Sanitized)
      await FirebaseFirestore.instance
          .collection('ads')
          .add(Sanitizer.sanitizeMap({
            'title': title,
            'imageUrl': imageUrl,
            'destinationUrl': url,
            'clicks': 0,
            'impressions': 0,
            'active': true,
            'ownerId': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
          }));

      EasyLoading.showSuccess("Ad Published Successfully!");
      if (mounted) Navigator.pop(context);
    } catch (e) {
      EasyLoading.showError("Failed to publish ad: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
      EasyLoading.dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DesktopContainer(
      child: Scaffold(
        appBar: AppBar(title: const Text("Create New Ad")),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[400]!),
                    image: _imageFile != null
                        ? DecorationImage(
                            image: FileImage(_imageFile!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _imageFile == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate,
                                size: 40, color: Colors.grey[600]),
                            const SizedBox(height: 8),
                            Text("Tap to select banner image",
                                style: TextStyle(color: Colors.grey[700])),
                          ],
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 24),
              InputField(
                controller: _titleController,
                hintText: "e.g. Summer Real Estate Promo",
                fieldName: "Ad Title (Internal)",
              ),
              const SizedBox(height: 16),
              InputField(
                controller: _urlController,
                hintText: "https://example.com/promo",
                fieldName: "Destination Link (Optional)",
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 32),
              ActionButton(
                title: _isLoading ? "Publishing..." : "Publish Ad",
                onPressed: _isLoading ? () {} : _uploadAd,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

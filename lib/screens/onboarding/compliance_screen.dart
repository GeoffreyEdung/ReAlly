import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:really/components/constants/compliance_agreements.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/screens/onboarding/pending_approval_screen.dart';

class ComplianceScreen extends StatefulWidget {
  final String agreementText;
  final UserType userType;
  final bool requiresDocuments; // For Sign Wranglers

  const ComplianceScreen({
    super.key,
    required this.agreementText,
    required this.userType,
    this.requiresDocuments = false,
  });

  @override
  State<ComplianceScreen> createState() => _ComplianceScreenState();
}

class _ComplianceScreenState extends State<ComplianceScreen> {
  bool _agreedToTerms = false;
  File? _driversLicenseImage;
  File? _insuranceImage;
  DateTime? _dlExpiryDate;
  DateTime? _insuranceExpiryDate;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get _effectiveAgreementText {
    if (widget.agreementText.trim().isNotEmpty) {
      return widget.agreementText;
    }
    final text = ComplianceAgreements.getForType(widget.userType);
    if (text.trim().isNotEmpty) {
      return text;
    }
    return ComplianceAgreements.brokerAgreement;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compliance Agreement'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Please review and accept the terms',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // Agreement Text
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _effectiveAgreementText,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Document Upload Section (Sign Wranglers only)
              if (widget.requiresDocuments) ...[
                const Text(
                  'Required Documents',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),

                // Driver's License
                _buildDocumentUpload(
                  title: 'Driver\'s License',
                  image: _driversLicenseImage,
                  onTap: () => _pickImage(true),
                ),
                if (_driversLicenseImage != null) _buildDatePicker(true),
                const SizedBox(height: 15),

                // Insurance Document
                _buildDocumentUpload(
                  title: 'Valid Insurance',
                  image: _insuranceImage,
                  onTap: () => _pickImage(false),
                ),
                if (_insuranceImage != null) _buildDatePicker(false),
                const SizedBox(height: 20),
              ],

              // Agreement Checkbox
              CheckboxListTile(
                value: _agreedToTerms,
                onChanged: (value) {
                  setState(() {
                    _agreedToTerms = value ?? false;
                  });
                },
                title: const Text(
                  'I have read and agree to these terms.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 10),

              // Professional Feedback Hint
              if (!_canProceed())
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      !_agreedToTerms
                          ? "Please accept the terms to continue"
                          : "Upload of all required documents is mandatory",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.red,
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // Continue Button
              Center(
                child: ActionButton(
                  title: 'Continue',
                  onPressed: _canProceed() ? _saveCompliance : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentUpload({
    required String title,
    required File? image,
    required VoidCallback onTap,
  }) {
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
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: image != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(image, fit: BoxFit.cover),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.upload_file,
                          size: 40, color: Colors.grey.shade600),
                      const SizedBox(height: 8),
                      Text(
                        'Tap to upload $title',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildDatePicker(bool isDriversLicense) {
    final selectedDate =
        isDriversLicense ? _dlExpiryDate : _insuranceExpiryDate;
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: InkWell(
        onTap: () async {
          final date = await showDatePicker(
            context: context,
            initialDate: selectedDate ?? DateTime.now().add(const Duration(days: 30)),
            firstDate: DateTime.now(),
            lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
          );
          if (date != null) {
            setState(() {
              if (isDriversLicense) {
                _dlExpiryDate = date;
              } else {
                _insuranceExpiryDate = date;
              }
            });
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
            color: Colors.white,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                selectedDate == null
                    ? "Select Expiration Date"
                    : "Expires: ${selectedDate.month}/${selectedDate.day}/${selectedDate.year}",
                style: TextStyle(
                  color: selectedDate == null ? Colors.red : Colors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Icon(Icons.calendar_today, size: 20, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(bool isDriversLicense) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        if (isDriversLicense) {
          _driversLicenseImage = File(pickedFile.path);
        } else {
          _insuranceImage = File(pickedFile.path);
        }
      });
    }
  }

  bool _canProceed() {
    if (!_agreedToTerms) return false;

    if (widget.requiresDocuments) {
      return _driversLicenseImage != null &&
          _insuranceImage != null &&
          _dlExpiryDate != null &&
          _insuranceExpiryDate != null;
    }

    return true;
  }

  Future<void> _saveCompliance() async {
    EasyLoading.show();

    try {
      final userId = _auth.currentUser!.uid;
      Map<String, dynamic> updateData = {
        'complianceAccepted': true,
        'complianceAcceptedAt': FieldValue.serverTimestamp(),
        'complianceVersion': ComplianceAgreements.currentVersion,
      };

      // Upload documents if required
      if (widget.requiresDocuments) {
        if (_driversLicenseImage != null) {
          final licenseUrl =
              await _uploadDocument(_driversLicenseImage!, 'drivers_license');
          updateData['driversLicenseURL'] = licenseUrl;
          if (_dlExpiryDate != null) {
            updateData['dlExpiryDate'] = Timestamp.fromDate(_dlExpiryDate!);
          }
        }

        if (_insuranceImage != null) {
          final insuranceUrl =
              await _uploadDocument(_insuranceImage!, 'insurance');
          updateData['insuranceDocURL'] = insuranceUrl;
          if (_insuranceExpiryDate != null) {
            updateData['insuranceExpiryDate'] =
                Timestamp.fromDate(_insuranceExpiryDate!);
          }
        }

        updateData['complianceDocsVerified'] = false; // Pending verification
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .set(Sanitizer.sanitizeMap(updateData), SetOptions(merge: true));

      EasyLoading.dismiss();

      final userDoc = await _firestore.collection('users').doc(userId).get();
      final bool isApproved = userDoc.data()?['isApproved'] ?? false;

      // Navigate to appropriate screen based on user type
      if (!mounted) return;

      if (widget.userType == UserType.broker) {
        openBrokerBottomTabsScreen(context);
      } else if (widget.userType == UserType.ally) {
        if (!isApproved) {
          openNewScreenWithClearStack(context, const PendingApprovalScreen());
        } else {
          openAllyBottomTabsScreen(context);
        }
      } else if (widget.userType == UserType.signWrangler) {
        if (!isApproved) {
          openNewScreenWithClearStack(context, const PendingApprovalScreen());
        } else {
          openSignWranglerBottomTabsScreen(context);
        }
      } else {
        // Fallback for unexpected or late-resolved userType
        final resolvedType = fromString(userDoc.data()?['userType']);
        if (resolvedType == UserType.ally) {
          if (!isApproved) {
            openNewScreenWithClearStack(context, const PendingApprovalScreen());
          } else {
            openAllyBottomTabsScreen(context);
          }
        } else if (resolvedType == UserType.signWrangler) {
          if (!isApproved) {
            openNewScreenWithClearStack(context, const PendingApprovalScreen());
          } else {
            openSignWranglerBottomTabsScreen(context);
          }
        } else {
          openBrokerBottomTabsScreen(context);
        }
      }
    } catch (e, stack) {
      FirebaseCrashlytics.instance
          .recordError(e, stack, reason: 'Compliance Save Failure');
      EasyLoading.showError('Unable to complete compliance setup. Please try again.');
    }
  }

  Future<String> _uploadDocument(File file, String docType) async {
    final userId = _auth.currentUser!.uid;
    final ref = FirebaseStorage.instance
        .ref()
        .child('compliance')
        .child(userId)
        .child('$docType.jpg');

    await ref.putFile(file);
    return await ref.getDownloadURL();
  }
}

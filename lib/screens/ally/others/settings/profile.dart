import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:image_picker/image_picker.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/components/constants/service_categories.dart';
import 'package:really/screens/ally/others/settings/manage_packages.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/functions.dart';
import 'package:really/components/layout/desktop_container.dart';
import 'package:really/screens/broker/others/home/profile_preview.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/utils/text_validator.dart';
import 'package:really/utils/location_service.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:really/services/auth_service.dart';

class PhotographerProfileScreen extends StatefulWidget {
  const PhotographerProfileScreen({super.key});

  @override
  State<PhotographerProfileScreen> createState() =>
      _PhotographerProfileScreenState();
}

class _PhotographerProfileScreenState extends State<PhotographerProfileScreen> with WidgetsBindingObserver {
  FirebaseFirestore firestore = FirebaseFirestore.instance;
  FirebaseAuth auth = FirebaseAuth.instance;

  File? _image;
  String? photoURL;

  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController aboutController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController customCategoryController =
      TextEditingController();
  final TextEditingController serviceAddressController =
      TextEditingController();
  final TextEditingController serviceRadiusController =
      TextEditingController();
  final TextEditingController videoLink1Controller = TextEditingController();
  final TextEditingController videoLink2Controller = TextEditingController();

  final List<String> selectedTags = [];
  final List<String> customCategories = [];

  List<String> portfolioURLs = [];
  List<File> newPortfolioFiles = [];
  final List<Map<String, dynamic>> packages = [];
  bool _stripeSetupComplete = false;
  bool _isLaunchingStripe = false;

  String? freelancerType;
  String? driversLicenseURL;
  String? insuranceURL;
  File? _driversLicenseFile;
  File? _insuranceFile;
  final TextEditingController dlExpiryController = TextEditingController();
  final TextEditingController insuranceExpiryController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    fetchUserInfo();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    fullNameController.dispose();
    aboutController.dispose();
    priceController.dispose();
    customCategoryController.dispose();
    serviceAddressController.dispose();
    serviceRadiusController.dispose();
    videoLink1Controller.dispose();
    videoLink2Controller.dispose();
    dlExpiryController.dispose();
    insuranceExpiryController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isLaunchingStripe) {
      _isLaunchingStripe = false;
      _checkStripeStatus();
    }
  }

  Future<void> _checkStripeStatus() async {
    EasyLoading.show(status: 'Checking Stripe connection...');
    try {
      final result = await FirebaseFunctions.instance.httpsCallable('checkConnectStatus').call({});
      final isComplete = result.data['isSetupComplete'] as bool? ?? false;
      if (mounted) {
        setState(() {
          _stripeSetupComplete = isComplete;
        });
        if (isComplete) {
          EasyLoading.showSuccess("Stripe connected successfully!");
        } else {
          EasyLoading.showInfo("Stripe setup not complete yet.");
        }
      }
    } catch (e) {
      EasyLoading.showError("Failed to verify connection: $e");
    } finally {
      EasyLoading.dismiss();
    }
  }

  void fetchUserInfo() async {
    EasyLoading.show();
    try {
      var userInfo =
          (await firestore.collection("users").doc(auth.currentUser!.uid).get())
              .data();

      if (userInfo != null) {
        fullNameController.text = userInfo["fullName"] ?? "";
        aboutController.text = userInfo["about"] ?? "";
        priceController.text = userInfo["servicePrice"]?.toString() ?? "";
        selectedTags.addAll(List<String>.from(userInfo["serviceTags"] ?? []));
        customCategories
            .addAll(List<String>.from(userInfo["customCategories"] ?? []));
        portfolioURLs = List<String>.from(userInfo["portfolio"] ?? []);
        photoURL = userInfo["photoURL"];
        serviceAddressController.text = userInfo["serviceAddress"] ?? "";
        serviceRadiusController.text = userInfo["serviceRadius"]?.toString() ?? "25";
        videoLink1Controller.text = userInfo["videoLink1"] ?? "";
        videoLink2Controller.text = userInfo["videoLink2"] ?? "";
        packages
            .addAll(List<Map<String, dynamic>>.from(userInfo["packages"] ?? []));
        _stripeSetupComplete = userInfo["stripeConnectSetupComplete"] ?? false;
        
        freelancerType = userInfo["freelancerType"];
        driversLicenseURL = userInfo["driversLicenseURL"];
        insuranceURL = userInfo["insuranceURL"];
        dlExpiryController.text = userInfo["dlExpiryDate"] ?? "";
        insuranceExpiryController.text = userInfo["insuranceExpiryDate"] ?? "";
      }

      if (mounted) setState(() {});
    } catch (e) {
      EasyLoading.showError("Failed to load profile: $e");
    } finally {
      EasyLoading.dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DesktopContainer(
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text("Profile settings", style: TextStyle(fontSize: 18)),
          leading: const BackButton(),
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
              child: const Text("Service Categories",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                // Standard categories
                ...ServiceCategories.standardCategories.map((tag) {
                  final isSelected = selectedTags.contains(tag);
                  return ChoiceChip(
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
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
                    selectedColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? Theme.of(context).colorScheme.onPrimaryContainer
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                        side: BorderSide(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                        )),
                  );
                }),
                // Categories from Packages
                ...packages.map((pkg) {
                  final tag = pkg['category'] as String;
                  final isSelected = selectedTags.contains(tag);
                  return ChoiceChip(
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    label: Text("$tag (\$${pkg['price']})"),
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
                    selectedColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? Theme.of(context).colorScheme.onPrimaryContainer
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                        side: BorderSide(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                        )),
                  );
                }),
              ],
            ),
            const SizedBox(height: 15),
            Text(
              "Note: Add or edit custom categories and prices in 'Manage My Packages' below.",
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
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
                    border: Border.all(
                        color: Theme.of(context).colorScheme.outline),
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

            Align(
              alignment: Alignment.centerLeft,
              child: const Text("Portfolio Images",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 15),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ...portfolioURLs.map((url) {
                  return ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: CachedNetworkImage(
                        imageUrl: url,
                        width: 90,
                        height: 90,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          width: 90,
                          height: 90,
                          color: Colors.grey[200],
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          width: 90,
                          height: 90,
                          color: Colors.grey[300],
                          child: const Icon(Icons.error, color: Colors.grey),
                        ),
                      ),
                    );
                }),
                ...newPortfolioFiles.map((file) => ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.file(file,
                          width: 80, height: 80, fit: BoxFit.cover),
                    )),
                GestureDetector(
                  onTap: _addPortfolioImage,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.add, size: 30, color: Colors.grey),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),
            Align(
              alignment: Alignment.centerLeft,
              child: const Text("Video Links",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            InputField(
              controller: videoLink1Controller,
              hintText: "https://vimeo.com/... (optional)",
              fieldName: 'Video Link 1',
            ),
            InputField(
              controller: videoLink2Controller,
              hintText: "https://youtube.com/... (optional)",
              fieldName: 'Video Link 2',
            ),

            const SizedBox(height: 30),
            Align(
              alignment: Alignment.centerLeft,
              child: const Text("Service Area & Distance",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            InputField(
              controller: serviceAddressController,
              hintText: "Enter your base city or zip code",
              fieldName: 'Service Base Address',
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Expanded(
                  child: InputField(
                    controller: serviceRadiusController,
                    hintText: "e.g. 25",
                    fieldName: 'Service Radius (Miles)',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(top: 25.0),
                  child: Text("miles", style: TextStyle(color: Colors.grey[600])),
                ),
              ],
            ),
            const SizedBox(height: 30),
            ActionButton(
              title: "Manage My Packages",
              buttonColor: Colors.transparent,
              buttonTextColor: ReallyColors.deepBlue,
              onPressed: () {
                openNewScreen(context, const ManagePackagesScreen());
              },
            ),
            const SizedBox(height: 30),
            ActionButton(
              title: "Confirm",
              onPressed: () {
                saveProfile();
              },
            ),
            const SizedBox(height: 20),
            ActionButton(
              title: "Preview Profile",
              onPressed: () {
                final userId = FirebaseAuth.instance.currentUser?.uid;
                if (userId != null) {
                  openNewScreen(context, ProfilePreviewScreen(freelancerId: userId));
                }
              },
            ),
            const SizedBox(height: 20),
            if (freelancerType == "signWrangler" || freelancerType == "sign") ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text("Compliance Documents",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 15),
              _buildDocUploadSection("Driver's License", driversLicenseURL, _driversLicenseFile, () => _pickDocument("dl")),
              const SizedBox(height: 10),
              InputField(
                controller: dlExpiryController,
                hintText: "YYYY-MM-DD",
                fieldName: 'License Expiration Date',
              ),
              const SizedBox(height: 20),
              _buildDocUploadSection("Car Insurance", insuranceURL, _insuranceFile, () => _pickDocument("ins")),
              const SizedBox(height: 10),
              InputField(
                controller: insuranceExpiryController,
                hintText: "YYYY-MM-DD",
                fieldName: 'Insurance Expiration Date',
              ),
              const SizedBox(height: 30),
            ],
            // Bank Info Section
            GestureDetector(
              onTap: _isLaunchingStripe ? null : _launchStripeOnboarding,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _stripeSetupComplete 
                        ? Colors.green.withValues(alpha: 0.5) 
                        : Colors.orange.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.account_balance, 
                      color: _stripeSetupComplete ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Bank Account Details", style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            _stripeSetupComplete 
                                ? "Active • Ready for payouts"
                                : "Action Required • Set up direct deposit", 
                            style: TextStyle(
                              fontSize: 12, 
                              color: _stripeSetupComplete ? Colors.green.shade700 : Colors.orange.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isLaunchingStripe)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
            Center(
              child: TextButton(
                onPressed: () => _showDeleteConfirmation(context),
                child: const Text(
                  "Delete Account",
                  style: TextStyle(color: Colors.red, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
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

  Future<void> _launchStripeOnboarding() async {
    setState(() => _isLaunchingStripe = true);
    EasyLoading.show(status: 'Preparing secure link...');
    try {
      final functions = FirebaseFunctions.instance;
      final result = await functions.httpsCallable('createConnectOnboardingLink').call({});
      final urlStr = result.data['url'] as String?;
      
      if (urlStr != null) {
        final url = Uri.parse(urlStr);
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        } else {
          if (mounted) setState(() => _isLaunchingStripe = false);
          EasyLoading.showError("Could not open link");
        }
      } else {
        if (mounted) setState(() => _isLaunchingStripe = false);
        EasyLoading.showError("Failed to generate link");
      }
    } on FirebaseFunctionsException catch (e) {
      if (mounted) setState(() => _isLaunchingStripe = false);
      // Surface the real Stripe error message, not the generic INTERNAL label.
      final msg = e.message ?? e.code;
      EasyLoading.showError(msg, duration: const Duration(seconds: 6));
    } catch (e) {
      if (mounted) setState(() => _isLaunchingStripe = false);
      EasyLoading.showError("Unexpected error. Please try again.");
    } finally {
      EasyLoading.dismiss();
    }
  }

  Future<void> _pickDocument(String type) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) {
      setState(() {
        if (type == "dl") {
          _driversLicenseFile = File(picked.path);
        } else {
          _insuranceFile = File(picked.path);
        }
      });
    }
  }

  Widget _buildDocUploadSection(String title, String? url, File? localFile, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ReallyColors.softBlueGrey, width: 0.5),
        ),
        child: Row(
          children: [
            Icon(
              (url != null || localFile != null) ? Icons.check_circle : Icons.upload_file,
              color: (url != null || localFile != null) ? Colors.green : ReallyColors.deepBlue,
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Upload $title", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  if (localFile != null)
                    const Text("New file selected", style: TextStyle(color: Colors.green, fontSize: 11))
                  else if (url != null)
                    const Text("Uploaded", style: TextStyle(color: Colors.green, fontSize: 11))
                  else
                    const Text("Required for approval", style: TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addPortfolioImage() async {
    if ((portfolioURLs.length + newPortfolioFiles.length) >= 10) {
      EasyLoading.showError("You can only upload up to 10 portfolio images.");
      return;
    }
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => newPortfolioFiles.add(File(picked.path)));
    }
  }

  void saveProfile() async {
    EasyLoading.show();

    if (isInValid(fullNameController) ||
        isInValid(aboutController) ||
        isInValid(priceController) ||
        isInValid(serviceAddressController)) {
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

      for (var file in newPortfolioFiles) {
        final ref = FirebaseStorage.instance
            .ref()
            .child("portfolio")
            .child(userId)
            .child("${DateTime.now().millisecondsSinceEpoch}.jpg");

        await ref.putFile(file);
        final url = await ref.getDownloadURL();
        portfolioURLs.add(url);
      }

      // GEOSPATIAL: Geocode service address
      GeoPoint? serviceLocation;
      String? geohash;
      final locationService = LocationService();
      
      serviceLocation = await locationService.getCoordinatesFromAddress(serviceAddressController.text);
      if (serviceLocation != null) {
        geohash = locationService.getGeohash(serviceLocation.latitude, serviceLocation.longitude);
      }

      if (_driversLicenseFile != null) {
        EasyLoading.show(status: "Uploading DL...");
        final dlRef = FirebaseStorage.instance.ref("users/$userId/dl.jpg");
        await dlRef.putFile(_driversLicenseFile!);
        driversLicenseURL = await dlRef.getDownloadURL();
      }

      if (_insuranceFile != null) {
        EasyLoading.show(status: "Uploading Insurance...");
        final insRef = FirebaseStorage.instance.ref("users/$userId/insurance.jpg");
        await insRef.putFile(_insuranceFile!);
        insuranceURL = await insRef.getDownloadURL();
      }

      EasyLoading.show(status: "Saving Profile...");

      final profileDataMap = {
        "fullName": fullNameController.text,
        "about": aboutController.text,
        "servicePrice": priceController.text,
        "serviceTags": selectedTags,
        "customCategories": customCategories,
        "portfolio": portfolioURLs,
        "photoURL": photoURL,
        "videoLink1": videoLink1Controller.text.trim(),
        "videoLink2": videoLink2Controller.text.trim(),
        "serviceAddress": serviceAddressController.text.trim(),
        "serviceRadius": double.tryParse(serviceRadiusController.text) ?? 25.0,
        "serviceLocation": serviceLocation,
        "geohash": geohash,
      };

      if (freelancerType == "signWrangler" || freelancerType == "sign") {
        if (driversLicenseURL != null) profileDataMap["driversLicenseURL"] = driversLicenseURL!;
        if (insuranceURL != null) profileDataMap["insuranceURL"] = insuranceURL!;
        profileDataMap["dlExpiryDate"] = dlExpiryController.text.trim();
        profileDataMap["insuranceExpiryDate"] = insuranceExpiryController.text.trim();
      }

      final profileData = Sanitizer.sanitizeMap(profileDataMap);

      await firestore.collection("users").doc(userId).update(profileData);

      EasyLoading.showSuccess("Your information has been updated");

      setState(() {
        newPortfolioFiles.clear();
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
          "This action is permanent and will delete all your profile, portfolio, and package data. This cannot be undone.",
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
                // Done
              }
            },
            child: const Text("Delete permanently", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/sanitizer.dart';

class ProfilePreviewScreen extends StatefulWidget {
  final String freelancerId;
  final Map<String, dynamic>? freelancerData;

  const ProfilePreviewScreen({
    super.key,
    required this.freelancerId,
    this.freelancerData,
  });

  @override
  State<ProfilePreviewScreen> createState() => _ProfilePreviewScreenState();
}

class _ProfilePreviewScreenState extends State<ProfilePreviewScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isSaved = false;
  bool _isLoading = true;
  late Future<Map<String, dynamic>?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _checkIfSaved();
    _profileFuture = widget.freelancerData != null
        ? Future.value(widget.freelancerData)
        : _firestore
            .collection("users")
            .doc(widget.freelancerId)
            .get()
            .then((doc) => doc.data());
  }

  Future<void> _checkIfSaved() async {
    try {
      final brokerId = _auth.currentUser!.uid;
      final doc = await _firestore
          .collection('users')
          .doc(brokerId)
          .collection('saved_allies')
          .doc(widget.freelancerId)
          .get();

      setState(() {
        _isSaved = doc.exists;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleSaveAlly(Map<String, dynamic> allyData) async {
    try {
      final brokerId = _auth.currentUser!.uid;
      final allyRef = _firestore
          .collection('users')
          .doc(brokerId)
          .collection('saved_allies')
          .doc(widget.freelancerId);

      if (_isSaved) {
        // Remove from My Allies
        await allyRef.delete();
        EasyLoading.showSuccess('Removed from My Allies');
        setState(() {
          _isSaved = false;
        });
      } else {
        // Save to My Allies
        await allyRef.set(Sanitizer.sanitizeMap({
          'savedAt': FieldValue.serverTimestamp(),
          'allyName': allyData['fullName'] ?? '',
          'allyPhotoURL': allyData['photoURL'],
          'categories': allyData['serviceTags'] ?? [],
        }));
        EasyLoading.showSuccess(
            'Saved to My Allies! You\'ll get 10% fee on bookings');
        setState(() {
          _isSaved = true;
        });
      }
    } catch (e) {
      EasyLoading.showError('Failed to update My Allies');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!;
        final fullName = data["fullName"] ?? "";
        final about = data["about"] ?? "";
        final price = data["servicePrice"] ?? "";
        final tags = List<String>.from(data["serviceTags"] ?? []);
        final photoURL = data["photoURL"];

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title:
                const Text("Profile Preview", style: TextStyle(fontSize: 18)),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            actions: [
              if (_isSaved)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Chip(
                    label: Text(
                      'My Ally',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.surface,
                          fontSize: 12),
                    ),
                    backgroundColor: Colors.green,
                    avatar: Icon(Icons.star,
                        color: Theme.of(context).colorScheme.surface, size: 16),
                  ),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ProfileImage(photoURL: photoURL, size: 110),
                const SizedBox(height: 20),
                Text(fullName,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: tags
                      .map((tag) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Service Price: ",
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w500)),
                    Text("\$$price",
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface)),
                  ],
                ),
                const SizedBox(height: 10),
                // Fee indicator
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color:
                        _isSaved ? Colors.green.shade50 : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _isSaved
                          ? Colors.green.shade200
                          : Colors.orange.shade200,
                    ),
                  ),
                  child: Text(
                    _isSaved
                        ? 'Platform Fee: 10%'
                        : 'Platform Fee: 20% (Save to get 10%)',
                    style: TextStyle(
                      color: _isSaved
                          ? Colors.green.shade700
                          : Colors.orange.shade700,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 35),
                Align(
                  alignment: Alignment.centerLeft,
                  child: const Text("About",
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 10),
                Text(
                  about,
                  style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface,
                      height: 1.5),
                ),
                const SizedBox(height: 40),
                // Save/Remove button
                if (!_isLoading)
                  ActionButton(
                    title:
                        _isSaved ? 'Remove from My Allies' : 'Save as My Ally',
                    onPressed: () => _toggleSaveAlly(data),
                    buttonColor: _isSaved ? Colors.red : ReallyColors.deepBlue,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

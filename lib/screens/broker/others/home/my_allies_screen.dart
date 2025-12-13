import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/screens/broker/others/home/profile_preview.dart';
import 'package:really/utils/functions.dart';

class MyAlliesScreen extends StatefulWidget {
  const MyAlliesScreen({super.key});

  @override
  State<MyAlliesScreen> createState() => _MyAlliesScreenState();
}

class _MyAlliesScreenState extends State<MyAlliesScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final brokerId = _auth.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Allies'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('my_allies')
            .doc(brokerId)
            .collection('allies')
            .orderBy('savedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Something went wrong'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline,
                      size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'No saved Allies yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Save Allies to get 10% platform fee',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final allyId = doc.id;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: ProfileImage(
                    photoURL: data['allyPhotoURL'],
                    size: 50,
                  ),
                  title: Text(
                    data['allyName'] ?? 'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    (data['categories'] as List?)?.join(', ') ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Text(
                          '10% fee',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon:
                            const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _removeAlly(allyId, data['allyName']),
                      ),
                    ],
                  ),
                  onTap: () => _viewAllyProfile(allyId),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _removeAlly(String allyId, String? allyName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Ally'),
        content:
            Text('Remove ${allyName ?? 'this Ally'} from your saved list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final brokerId = _auth.currentUser!.uid;
        await _firestore
            .collection('my_allies')
            .doc(brokerId)
            .collection('allies')
            .doc(allyId)
            .delete();

        EasyLoading.showSuccess('Ally removed');
      } catch (e) {
        EasyLoading.showError('Failed to remove Ally');
      }
    }
  }

  Future<void> _viewAllyProfile(String allyId) async {
    try {
      final allyDoc = await _firestore.collection('users').doc(allyId).get();
      if (allyDoc.exists && mounted) {
        openNewScreen(
          context,
          ProfilePreviewScreen(
            freelancerId: allyId,
            freelancerData: allyDoc.data()!,
          ),
        );
      }
    } catch (e) {
      EasyLoading.showError('Failed to load profile');
    }
  }
}

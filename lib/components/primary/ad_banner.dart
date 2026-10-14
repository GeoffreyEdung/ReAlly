import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AdBanner extends StatefulWidget {
  /// Master toggle for Ad Sales. Dormant during platform bootstrapping.
  static const bool isEnabled = false;

  final double height;
  const AdBanner({super.key, this.height = 100});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _launchUrl(String docId, String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      // Log failure silently or handle error
    } else {
      // Increment clicks
      await _firestore.collection('ads').doc(docId).update({
        'clicks': FieldValue.increment(1),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AdBanner.isEnabled) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('ads')
          .where('active', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink(); // Hide if no active ads
        }

        final docs = snapshot.data!.docs;
        // Pick a random active ad to display
        final randomAd = docs[Random().nextInt(docs.length)];
        final data = randomAd.data() as Map<String, dynamic>;

        final imageUrl = data['imageUrl'] ?? '';
        final destinationUrl = data['destinationUrl'] ?? '';

        if (imageUrl.isEmpty) return const SizedBox.shrink();

        // Optional: Increment impressions here (use cautiously as it triggers frequent writes)
        // Keeping it simple for now to avoid massive write costs

        return GestureDetector(
          onTap: () {
            if (destinationUrl.isNotEmpty) {
              _launchUrl(randomAd.id, destinationUrl);
            }
          },
          child: Container(
            height: widget.height,
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              image: DecorationImage(
                image: NetworkImage(imageUrl),
                fit: BoxFit.cover,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: destinationUrl.isEmpty
                ? null
                : const Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: EdgeInsets.all(4.0),
                      child: Icon(Icons.open_in_new, color: Colors.white70, size: 16),
                    ),
                  ),
          ),
        );
      },
    );
  }
}

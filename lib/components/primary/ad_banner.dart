// Ad Banner Component - Inactive / Commented out per production requirements
import 'package:flutter/material.dart';

class AdBanner extends StatelessWidget {
  final double height;
  const AdBanner({super.key, this.height = 100});

  @override
  Widget build(BuildContext context) {
    // Ad Sales is completely deactivated and commented out
    return const SizedBox.shrink();
  }
}

/*
// ============================================================================
// Original Ad Banner Implementation (Commented out - Ad Sales inactive)
// ============================================================================
// import 'dart:math';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:url_launcher/url_launcher.dart';
//
// class _AdBannerState extends State<AdBanner> {
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
//
//   Future<void> _launchUrl(String docId, String url) async {
//     final Uri uri = Uri.parse(url);
//     if (await launchUrl(uri)) {
//       await _firestore.collection('ads').doc(docId).update({
//         'clicks': FieldValue.increment(1),
//       });
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return StreamBuilder<QuerySnapshot>(
//       stream: _firestore
//           .collection('ads')
//           .where('active', isEqualTo: true)
//           .snapshots(),
//       builder: (context, snapshot) {
//         if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//           return const SizedBox.shrink();
//         }
//         final docs = snapshot.data!.docs;
//         final randomAd = docs[Random().nextInt(docs.length)];
//         final data = randomAd.data() as Map<String, dynamic>;
//         final imageUrl = data['imageUrl'] ?? '';
//         final destinationUrl = data['destinationUrl'] ?? '';
//         if (imageUrl.isEmpty) return const SizedBox.shrink();
//         return GestureDetector(
//           onTap: () {
//             if (destinationUrl.isNotEmpty) {
//               _launchUrl(randomAd.id, destinationUrl);
//             }
//           },
//           child: Container(
//             height: widget.height,
//             width: double.infinity,
//             margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(12),
//               image: DecorationImage(
//                 image: NetworkImage(imageUrl),
//                 fit: BoxFit.cover,
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }
// ============================================================================
*/

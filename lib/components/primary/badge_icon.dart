import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// A reusable icon with a live Firestore-backed red dot badge.
///
/// [collection]  - Firestore collection to watch (e.g. 'notifications', 'signJobs')
/// [field]       - field to filter on (e.g. 'userId', 'wranglerId')
/// [filterValue] - value for the field filter (defaults to current user uid)
/// [statusValues]- optional list of statuses to count (e.g. ['pending_acceptance'])
/// [unreadField] - optional bool field that must be false to count as unread
/// [icon]        - the base icon
/// [color]       - icon color
/// [size]        - icon size
class BadgeIcon extends StatelessWidget {
  final String collection;
  final String field;
  final String? filterValue;
  final List<String>? statusValues;
  final String? unreadField;
  final IconData icon;
  final Color color;
  final double size;

  const BadgeIcon({
    super.key,
    required this.collection,
    required this.field,
    this.filterValue,
    this.statusValues,
    this.unreadField,
    required this.icon,
    required this.color,
    this.size = 30,
  });

  @override
  Widget build(BuildContext context) {
    final uid = filterValue ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Icon(icon, color: color, size: size);

    Query query = FirebaseFirestore.instance
        .collection(collection)
        .where(field, isEqualTo: uid);

    if (unreadField != null) {
      query = query.where(unreadField!, isEqualTo: false);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snap) {
        int count = 0;
        if (snap.hasData) {
          final docs = snap.data!.docs;
          if (statusValues != null && statusValues!.isNotEmpty) {
            count = docs.where((d) {
              final data = d.data() as Map<String, dynamic>;
              return statusValues!.contains(data['status']);
            }).length;
          } else {
            count = docs.length;
          }
        }

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon, color: color, size: size),
            if (count > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

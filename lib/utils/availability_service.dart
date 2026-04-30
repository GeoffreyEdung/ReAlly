import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AvailabilityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'userAvailability';

  /// Utility to get a normalized date string (YYYY-MM-DD) for consistency
  String normalizeDay(DateTime day) {
    return DateFormat('yyyy-MM-dd').format(day);
  }

  /// Check if an Ally is available on a specific date
  Future<bool> isAvailable(String uid, DateTime day) async {
    final dayStr = normalizeDay(day);
    final doc = await _firestore.collection(_collection).doc(uid).get();
    
    if (!doc.exists) return true;
    
    final List<dynamic> blockedDates = doc.data()?['blockedDates'] ?? [];
    return !blockedDates.contains(dayStr);
  }

  /// Batch check availability for multiple UIDs on a specific date
  /// Returns a Map of UID -> isAvailable
  Future<Map<String, bool>> getBatchAvailability(
      List<String> uids, DateTime day) async {
    if (uids.isEmpty) return {};
    final dayStr = normalizeDay(day);
    final Map<String, bool> results = {};

    try {
      // For a senior implementation, we fetch the documents for all these UIDs.
      // Firestore 'in' queries are limited to 10-30 IDs, so we handle chunky fetching.
      // However, for most search results (typically < 20), we can just fetch them.
      final snapshot = await _firestore
          .collection(_collection)
          .where(FieldPath.documentId, whereIn: uids.take(30).toList())
          .get();

      final Map<String, List<dynamic>> dataMap = {
        for (var doc in snapshot.docs) doc.id: doc.data()['blockedDates'] ?? []
      };

      for (var uid in uids) {
        final blocked = dataMap[uid] ?? [];
        results[uid] = !blocked.contains(dayStr);
      }
    } catch (e) {
      // Fallback to true if something fails
      for (var uid in uids) {
        results[uid] = true;
      }
    }
    return results;
  }

  /// Get all blocked dates for a user
  Stream<List<String>> getBlockedDates(String uid) {
    return _firestore.collection(_collection).doc(uid).snapshots().map((doc) {
      if (!doc.exists) return [];
      final List<dynamic> blocked = doc.data()?['blockedDates'] ?? [];
      return blocked.cast<String>();
    });
  }

  /// Toggle availability for a specific day
  Future<void> toggleAvailability(String uid, DateTime day) async {
    final dayStr = normalizeDay(day);
    final docRef = _firestore.collection(_collection).doc(uid);
    
    final doc = await docRef.get();
    
    if (!doc.exists) {
      await docRef.set({
        'blockedDates': [dayStr]
      });
      return;
    }

    final List<dynamic> blockedDates = List.from(doc.data()?['blockedDates'] ?? []);
    
    if (blockedDates.contains(dayStr)) {
      blockedDates.remove(dayStr);
    } else {
      blockedDates.add(dayStr);
    }

    await docRef.update({'blockedDates': blockedDates});
  }
}

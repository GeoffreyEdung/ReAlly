import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AvailabilityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'userAvailability';

  /// Utility to get a normalized date string (YYYY-MM-DD) for consistency
  String _normalizeDay(DateTime day) {
    return DateFormat('yyyy-MM-dd').format(day);
  }

  /// Check if an Ally is available on a specific date
  Future<bool> isAvailable(String uid, DateTime day) async {
    final dayStr = _normalizeDay(day);
    final doc = await _firestore.collection(_collection).doc(uid).get();
    
    if (!doc.exists) return true;
    
    final List<dynamic> blockedDates = doc.data()?['blockedDates'] ?? [];
    return !blockedDates.contains(dayStr);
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
    final dayStr = _normalizeDay(day);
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

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class InventoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection reference
  CollectionReference get _inventory => _firestore.collection('inventory');

  /// Fetches the inventory stream for real-time UI updates
  Stream<QuerySnapshot> getInventoryStream() {
    return _inventory.snapshots();
  }

  /// Checks in an item (Sets status to 'In')
  Future<void> checkInItem(String qrId) async {
    try {
      EasyLoading.show(status: "Checking in...");

      final doc = await _inventory.doc(qrId).get();
      if (!doc.exists) {
        // Create new item if it doesn't exist
        await _inventory.doc(qrId).set({
          'id': qrId,
          'status': 'In',
          'lastUpdated': FieldValue.serverTimestamp(),
          'type': qrId.contains('sign') ? 'Sign' : 'Lockbox',
          'assignedTo': null,
          'address': null,
        });
      } else {
        await _inventory.doc(qrId).update({
          'status': 'In',
          'lastUpdated': FieldValue.serverTimestamp(),
          'assignedTo': null,
          'address': null,
        });
      }

      EasyLoading.showSuccess("Item Checked In");
    } catch (e) {
      EasyLoading.showError("Failed to check in: $e");
    }
  }

  /// Checks out an item (Sets status to 'Out')
  Future<void> checkOutItem(String qrId,
      {String? assignedTo, String? address}) async {
    try {
      EasyLoading.show(status: "Checking out...");

      final doc = await _inventory.doc(qrId).get();
      if (!doc.exists) {
        // Create new item if it doesn't exist
        await _inventory.doc(qrId).set({
          'id': qrId,
          'status': 'Out',
          'lastUpdated': FieldValue.serverTimestamp(),
          'type': qrId.contains('sign') ? 'Sign' : 'Lockbox',
          'assignedTo': assignedTo,
          'address': address,
        });
      } else {
        await _inventory.doc(qrId).update({
          'status': 'Out',
          'lastUpdated': FieldValue.serverTimestamp(),
          'assignedTo': assignedTo,
          'address': address,
        });
      }

      EasyLoading.showSuccess("Item Checked Out");
    } catch (e) {
      EasyLoading.showError("Failed to check out: $e");
    }
  }
}

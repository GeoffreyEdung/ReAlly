import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/utils/location_service.dart';
import 'package:really/utils/sanitizer.dart';

class InventoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LocationService _locationService = LocationService();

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
        await _inventory.doc(qrId).set(Sanitizer.sanitizeMap({
          'id': qrId,
          'status': 'In',
          'lastUpdated': FieldValue.serverTimestamp(),
          'type': qrId.contains('sign') ? 'Sign' : 'Lockbox',
          'assignedTo': null,
          'address': null,
        }));
      } else {
        await _inventory.doc(qrId).update(Sanitizer.sanitizeMap({
          'status': 'In',
          'lastUpdated': FieldValue.serverTimestamp(),
          'assignedTo': null,
          'address': null,
          'location': null,
          'geohash': null,
        }));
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

      GeoPoint? location;
      String? geohash;

      if (address != null && address.isNotEmpty) {
        location = await _locationService.getCoordinatesFromAddress(address);
        if (location != null) {
          geohash = _locationService.getGeohash(location.latitude, location.longitude);
        }
      }

      final doc = await _inventory.doc(qrId).get();
      final data = {
        'id': qrId,
        'status': 'Out',
        'lastUpdated': FieldValue.serverTimestamp(),
        'type': qrId.contains('sign') ? 'Sign' : 'Lockbox',
        'assignedTo': assignedTo,
        'address': Sanitizer.sanitize(address ?? ''),
        'location': location,
        'geohash': geohash,
      };

      if (!doc.exists) {
        await _inventory.doc(qrId).set(Sanitizer.sanitizeMap(data));
      } else {
        await _inventory.doc(qrId).update(Sanitizer.sanitizeMap(data));
      }

      EasyLoading.showSuccess("Item Checked Out");
    } catch (e) {
      EasyLoading.showError("Failed to check out: $e");
    }
  }
}

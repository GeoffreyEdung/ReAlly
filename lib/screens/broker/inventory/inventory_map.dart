import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class InventoryMapScreen extends StatefulWidget {
  const InventoryMapScreen({super.key});

  @override
  State<InventoryMapScreen> createState() => _InventoryMapScreenState();
}

class _InventoryMapScreenState extends State<InventoryMapScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _loadMarkers();
  }

  Future<void> _loadMarkers() async {
    final user = _auth.currentUser;
    if (user == null) return;

    // Fetch items that have a location (GeoPoint)
    final snapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('inventory')
        .where('status', isEqualTo: 'Out')
        .get();

    if (!mounted) return;

    setState(() {
      _markers.clear();
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final GeoPoint? location = data['location'];
        if (location != null) {
          _markers.add(
            Marker(
              markerId: MarkerId(doc.id),
              position: LatLng(location.latitude, location.longitude),
              infoWindow: InfoWindow(
                title: data['name'] ?? 'Sign',
                snippet: data['address'] ?? 'No address',
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                data['type'] == 'Lockbox' 
                    ? BitmapDescriptor.hueAzure 
                    : BitmapDescriptor.hueRed,
              ),
            ),
          );
        }
      }
    });

    // Fit camera to markers if any
    if (_markers.isNotEmpty && _mapController != null) {
      _fitBounds();
    }
  }

  void _fitBounds() {
    if (_markers.isEmpty) return;
    
    double minLat = _markers.first.position.latitude;
    double maxLat = _markers.first.position.latitude;
    double minLng = _markers.first.position.longitude;
    double maxLng = _markers.first.position.longitude;

    for (var m in _markers) {
      if (m.position.latitude < minLat) minLat = m.position.latitude;
      if (m.position.latitude > maxLat) maxLat = m.position.latitude;
      if (m.position.longitude < minLng) minLng = m.position.longitude;
      if (m.position.longitude > maxLng) maxLng = m.position.longitude;
    }

    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        50.0, // Padding
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Inventory Map"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMarkers,
          ),
        ],
      ),
      body: GoogleMap(
        initialCameraPosition: const CameraPosition(
          target: LatLng(36.1627, -86.7816), // Nashville, TN (ReAlly launch market)
          zoom: 10,
        ),
        onMapCreated: (controller) {
          _mapController = controller;
          _fitBounds();
        },
        markers: _markers,
        myLocationEnabled: true,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:really/utils/location_service.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/components/layout/desktop_container.dart';

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  final LocationService _locationService = LocationService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  GoogleMapController? _mapController;
  Position? _currentPosition;
  final Set<Marker> _markers = {};
  final double _searchRadius = 25.0; // Miles
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadInitialLocation();
  }

  Future<void> _loadInitialLocation() async {
    final pos = await _locationService.getCurrentLocation();
    if (pos != null && mounted) {
      setState(() {
        _currentPosition = pos;
      });
      _searchNearbyPros();
      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(pos.latitude, pos.longitude),
            zoom: 10,
          ),
        ),
      );
    }
  }

  Future<void> _searchNearbyPros() async {
    if (_currentPosition == null) return;
    setState(() => _isLoading = true);

    try {
      // 1. Get Professionals from Firestore
      // For a senior implementation, we'd use geohash range queries here.
      // For now, we fetch Allies and Wranglers and filter by distance.
      final snapshot = await _firestore
          .collection('users')
          .where('userType', whereIn: ['Ally', 'Sign Wrangler'])
          .get();

      final List<Marker> newMarkers = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final GeoPoint? location = data['serviceLocation'];
        if (location == null) continue;

        final distance = _locationService.calculateDistanceInMiles(
          GeoPoint(_currentPosition!.latitude, _currentPosition!.longitude),
          location,
        );

        if (distance <= _searchRadius) {
          newMarkers.add(
            Marker(
              markerId: MarkerId(doc.id),
              position: LatLng(location.latitude, location.longitude),
              infoWindow: InfoWindow(
                title: data['fullName'] ?? 'Professional',
                snippet: "${data['userType']} • ${distance.toStringAsFixed(1)} miles away",
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                data['userType'] == 'Ally' 
                    ? BitmapDescriptor.hueBlue 
                    : BitmapDescriptor.hueOrange,
              ),
            ),
          );
        }
      }

      setState(() {
        _markers.clear();
        _markers.addAll(newMarkers);
      });
    } catch (e) {
      // Handle discovery error silently in production
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DesktopContainer(
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Discovery", style: TextStyle(fontWeight: FontWeight.bold)),
          actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _searchNearbyPros,
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              // Distance filter coming in future update
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(
                _currentPosition?.latitude ?? 37.7749, // Default to SF if null
                _currentPosition?.longitude ?? -122.4194,
              ),
              zoom: 12,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
              if (_currentPosition != null) {
                _searchNearbyPros();
              }
            },
            markers: _markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
          ),
          
          if (_isLoading)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(color: ReallyColors.deepBlue2),
            ),
          
          // Floating overlay for results summary
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: ReallyColors.deepBlue2),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Find local Allies and Sign Wranglers near your location.",
                      style: TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
}

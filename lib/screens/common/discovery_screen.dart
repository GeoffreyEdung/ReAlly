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
  final double _searchRadius = 25.0;
  bool _isLoading = false;
  bool _isLocating = true;

  @override
  void initState() {
    super.initState();
    _loadInitialLocation();
  }

  Future<void> _loadInitialLocation() async {
    final pos = await _locationService.getCurrentLocation();
    if (mounted) {
      setState(() {
        _currentPosition = pos;
        _isLocating = false;
      });
      if (pos != null) {
        _searchNearbyPros();
        _mapController?.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: LatLng(pos.latitude, pos.longitude),
              zoom: 12,
            ),
          ),
        );
      }
    }
  }

  Future<void> _searchNearbyPros() async {
    if (_currentPosition == null) return;
    setState(() => _isLoading = true);

    try {
      // 1. Get Professionals from Firestore
      // Fetch both lowercase and capitalized representations for backward compatibility
      final snapshot = await _firestore
          .collection('users')
          .where('userType', whereIn: ['ally', 'signWrangler', 'Ally', 'Sign Wrangler']).get();

      final List<Marker> newMarkers = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final GeoPoint? location = data['serviceLocation'];
        if (location == null) continue;

        // Approval Gate: Only show approved and non-suspended providers on the map
        if (data['isApproved'] != true || data['status'] == 'Suspended') continue;

        final distance = _locationService.calculateDistanceInMiles(
          GeoPoint(_currentPosition!.latitude, _currentPosition!.longitude),
          location,
        );

        if (distance <= _searchRadius) {
          final isAlly = data['userType'] == 'ally' || data['userType'] == 'Ally';
          newMarkers.add(
            Marker(
              markerId: MarkerId(doc.id),
              position: LatLng(location.latitude, location.longitude),
              infoWindow: InfoWindow(
                title: data['fullName'] ?? 'Professional',
                snippet:
                    "${isAlly ? 'Ally' : 'Sign Wrangler'} • ${distance.toStringAsFixed(1)} miles away",
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                isAlly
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
    if (_isLocating) {
      return DesktopContainer(
        child: Scaffold(
          appBar: AppBar(
            title: const Text("Map",
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          body: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text("Getting your location...",
                    style: TextStyle(fontSize: 14, color: Colors.grey)),
              ],
            ),
          ),
        ),
      );
    }

    // Default to Nashville, TN (the launch market) if GPS is unavailable
    final double mapLat = _currentPosition?.latitude ?? 36.1627;
    final double mapLng = _currentPosition?.longitude ?? -86.7816;

    return DesktopContainer(
      child: Scaffold(
        appBar: AppBar(
          title:
              const Text("Map", style: TextStyle(fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _isLoading ? null : _searchNearbyPros,
            ),
          ],
        ),
        body: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(mapLat, mapLng),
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
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: ReallyColors.deepBlue2),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _currentPosition != null
                            ? "Showing professionals within ${_searchRadius.toInt()} miles of your location."
                            : "Enable location for personalized results. Showing Nashville, TN.",
                        style: const TextStyle(fontSize: 14),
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

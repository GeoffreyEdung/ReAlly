import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';

class JobMap extends StatefulWidget {
  final String pickupAddress;
  final String dropoffAddress;
  final double height;

  const JobMap({
    super.key,
    required this.pickupAddress,
    required this.dropoffAddress,
    this.height = 250,
  });

  @override
  State<JobMap> createState() => _JobMapState();
}

class _JobMapState extends State<JobMap> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _geocodeAddresses();
  }

  Future<void> _geocodeAddresses() async {
    try {
      Set<Marker> tempMarkers = {};
      LatLng? firstLocation;

      // Geocode Pickup
      if (widget.pickupAddress.isNotEmpty) {
        List<Location> pickupLocations = await locationFromAddress(widget.pickupAddress);
        if (pickupLocations.isNotEmpty) {
          final loc = pickupLocations.first;
          firstLocation = LatLng(loc.latitude, loc.longitude);
          tempMarkers.add(
            Marker(
              markerId: const MarkerId('pickup'),
              position: firstLocation,
              infoWindow: const InfoWindow(title: 'Pickup Location'),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
            ),
          );
        }
      }

      // Geocode Dropoff
      if (widget.dropoffAddress.isNotEmpty) {
        List<Location> dropoffLocations = await locationFromAddress(widget.dropoffAddress);
        if (dropoffLocations.isNotEmpty) {
          final loc = dropoffLocations.first;
          final latLng = LatLng(loc.latitude, loc.longitude);
          firstLocation ??= latLng;
          tempMarkers.add(
            Marker(
              markerId: const MarkerId('dropoff'),
              position: latLng,
              infoWindow: const InfoWindow(title: 'Drop-off / Install Location'),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            ),
          );
        }
      }

      if (mounted) {
        setState(() {
          _markers = tempMarkers;
          _isLoading = false;
        });

        // Fit map bounds to show all markers
        if (_markers.isNotEmpty && _mapController != null) {
          _fitBounds();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _fitBounds() {
    if (_markers.isEmpty || _mapController == null) return;
    
    if (_markers.length == 1) {
      _mapController!.animateCamera(CameraUpdate.newLatLngZoom(_markers.first.position, 14.0));
      return;
    }

    double minLat = _markers.first.position.latitude;
    double minLong = _markers.first.position.longitude;
    double maxLat = _markers.first.position.latitude;
    double maxLong = _markers.first.position.longitude;

    for (var m in _markers) {
      if (m.position.latitude < minLat) minLat = m.position.latitude;
      if (m.position.latitude > maxLat) maxLat = m.position.latitude;
      if (m.position.longitude < minLong) minLong = m.position.longitude;
      if (m.position.longitude > maxLong) maxLong = m.position.longitude;
    }

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLong),
          northeast: LatLng(maxLat, maxLong),
        ),
        50.0, // padding
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.grey[800], // fallback color
      ),
      clipBehavior: Clip.hardEdge,
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : GoogleMap(
              onMapCreated: (controller) {
                _mapController = controller;
                _fitBounds();
              },
              initialCameraPosition: CameraPosition(
                target: _markers.isNotEmpty ? _markers.first.position : const LatLng(39.8283, -98.5795), // Default US center
                zoom: 4,
              ),
              markers: _markers,
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              scrollGesturesEnabled: false,
            ),
    );
  }
}

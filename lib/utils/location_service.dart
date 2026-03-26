import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dart_geohash/dart_geohash.dart';

class LocationService {
  final _geoHasher = GeoHasher();

  /// Converts a physical address string into a Firestore GeoPoint
  Future<GeoPoint?> getCoordinatesFromAddress(String address) async {
    try {
      List<Location> locations = await locationFromAddress(address);
      if (locations.isNotEmpty) {
        return GeoPoint(locations.first.latitude, locations.first.longitude);
      }
    } catch (e) {
      // Handle geocoding error silently
    }
    return null;
  }

  /// Calculates the geohash for a given latitude and longitude
  String getGeohash(double lat, double lng) {
    return _geoHasher.encode(lng, lat); // geohash library usually takes (lng, lat)
  }

  /// Requests permission and gets current position
  Future<Position?> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }

    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition();
  }

  /// Calculates distance between two points in miles
  double calculateDistanceInMiles(GeoPoint p1, GeoPoint p2) {
    double distanceInMeters = Geolocator.distanceBetween(
      p1.latitude,
      p1.longitude,
      p2.latitude,
      p2.longitude,
    );
    return distanceInMeters / 1609.34; // Convert meters to miles
  }
}

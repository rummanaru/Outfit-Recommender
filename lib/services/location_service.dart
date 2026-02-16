import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

/// ──────────────────────────────────────────────
/// LocationService — auto-detect user's city
/// ──────────────────────────────────────────────
/// Uses device GPS to get lat/lng, then reverse-
/// geocodes to a city name for the weather API.
/// CS 125 component: CONTEXT (implicit signal)
/// ──────────────────────────────────────────────

class LocationResult {
  final double latitude;
  final double longitude;
  final String city;

  LocationResult({
    required this.latitude,
    required this.longitude,
    required this.city,
  });
}

class LocationService {
  /// Check & request permissions, then get current position + city name.
  /// Returns null if the user denies permission or location is unavailable.
  Future<LocationResult?> getCurrentLocation() async {
    try {
      // 1. Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('Location services are disabled.');
        return null;
      }

      // 2. Check / request permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('Location permission denied.');
          return null;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        print('Location permission permanently denied.');
        return null;
      }

      // 3. Get current position
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low, // coarse is fine for weather
          timeLimit: Duration(seconds: 10),
        ),
      );

      // 4. Reverse-geocode to city name
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      String city = 'Unknown';
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        // Use locality (city), fall back to subAdministrativeArea or admin area
        city = place.locality ??
            place.subAdministrativeArea ??
            place.administrativeArea ??
            'Unknown';
      }

      return LocationResult(
        latitude: position.latitude,
        longitude: position.longitude,
        city: city,
      );
    } catch (e) {
      print('Location detection failed: $e');
      return null;
    }
  }
}

import 'package:geolocator/geolocator.dart';

class LocationService {
  // Check whether location service is enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // Request location permission
  Future<LocationPermission> requestPermission() async {
    LocationPermission permission =
    await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    return permission;
  }

  // Get current device location
  Future<Position> getCurrentLocation() async {
    // Check GPS service
    final serviceEnabled =
    await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception(
        'Location service is disabled. Please enable GPS.',
      );
    }

    // Check and request permission
    final permission = await requestPermission();

    if (permission == LocationPermission.denied) {
      throw Exception('Location permission denied.');
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permission permanently denied. '
            'Please enable it from app settings.',
      );
    }

    // Get current position
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  // Get latitude and longitude
  Future<Map<String, double>> getCoordinates() async {
    final position = await getCurrentLocation();

    return {
      'latitude': position.latitude,
      'longitude': position.longitude,
    };
  }
}

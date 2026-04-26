import 'package:geolocator/geolocator.dart';

class LocationService {
  LocationService._();
  static final instance = LocationService._();

  /// Request permission and get current position.
  /// Returns null if permission denied or error.
  Future<Position?> getCurrentPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (_) {
      return null;
    }
  }

  /// Calculate distance in km between two coordinates
  double distanceInKm(
    double lat1, double lon1,
    double lat2, double lon2,
  ) {
    final metres = Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
    return metres / 1000;
  }
}
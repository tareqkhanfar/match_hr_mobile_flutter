import 'package:geolocator/geolocator.dart';

// =============================================================================
// Location Service — GPS capture for attendance check-in/out
// Location is REQUIRED: every method that fails throws [LocationException]
// with a stable [code] so the UI can show a bilingual message.
// =============================================================================

/// Stable error codes for location failures.
enum LocationErrorCode {
  serviceDisabled, // GPS/location services turned off on the device
  permissionDenied, // user denied the runtime permission
  permissionDeniedForever, // user selected "Don't ask again" / blocked in settings
  timeout, // couldn't get a fix in time
  unknown,
}

class LocationException implements Exception {
  final LocationErrorCode code;
  LocationException(this.code);
  @override
  String toString() => 'LocationException($code)';
}

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  /// Returns the current position, or throws [LocationException] if location
  /// services are disabled or permission is not granted.
  ///
  /// Because attendance requires GPS, callers should surface the error and
  /// abort the check-in/out when this throws.
  Future<Position> getCurrentPosition() async {
    // 1. Location services (GPS) must be enabled at the OS level.
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationException(LocationErrorCode.serviceDisabled);
    }

    // 2. Runtime permission.
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw LocationException(LocationErrorCode.permissionDenied);
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocationException(LocationErrorCode.permissionDeniedForever);
    }

    // 3. Get a fix (with a sane timeout).
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      // Fall back to the last known position if a fresh fix times out.
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return last;
      throw LocationException(LocationErrorCode.timeout);
    }
  }

  /// Opens the device's location settings so the user can enable GPS.
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  /// Opens the app settings so the user can grant a permanently-denied
  /// permission.
  Future<void> openAppSettings() => Geolocator.openAppSettings();
}

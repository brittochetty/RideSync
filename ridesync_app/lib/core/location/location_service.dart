import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';

/// Immutable snapshot of the rider's current geographic location.
class LocationSnapshot {
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final String displayName;
  final DateTime updatedAt;

  const LocationSnapshot({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.displayName,
    required this.updatedAt,
  });
}

/// Abstract contract for real-time GPS tracking and reverse geocoding.
/// Allows swapping OpenStreetMap for Google Maps Geocoding API without touching UI.
abstract class ILocationService {
  /// Checks and requests location permission if needed.
  Future<bool> ensurePermission();

  /// Fetches the current GPS position once.
  Future<LocationSnapshot> getCurrentLocation();

  /// Streams live location updates whenever the rider moves >= [distanceFilterMeters].
  Stream<LocationSnapshot> watchLocation({int distanceFilterMeters = 300});
}

/// Concrete implementation using [Geolocator] + OpenStreetMap Nominatim reverse geocoding.
class LocationServiceImpl implements ILocationService {
  final Dio _geocoderDio;

  LocationServiceImpl([Dio? geocoderDio])
      : _geocoderDio = geocoderDio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
                headers: {
                  'Accept': 'application/json',
                  // Nominatim asks for a descriptive User-Agent
                  'User-Agent': 'RideSyncApp/1.0',
                },
              ),
            );

  @override
  Future<bool> ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  @override
  Future<LocationSnapshot> getCurrentLocation() async {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
    return _toSnapshot(pos);
  }

  @override
  Stream<LocationSnapshot> watchLocation({int distanceFilterMeters = 300}) {
    final settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: distanceFilterMeters,
    );
    return Geolocator.getPositionStream(locationSettings: settings)
        .asyncMap(_toSnapshot);
  }

  Future<LocationSnapshot> _toSnapshot(Position pos) async {
    final label = await _reverseGeocode(pos.latitude, pos.longitude);
    return LocationSnapshot(
      latitude: pos.latitude,
      longitude: pos.longitude,
      accuracyMeters: pos.accuracy,
      displayName: label,
      updatedAt: DateTime.now(),
    );
  }

  Future<String> _reverseGeocode(double lat, double lng) async {
    try {
      final res = await _geocoderDio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': lat,
          'lon': lng,
          'zoom': 16,
          'addressdetails': 1,
        },
      );
      final data = res.data;
      if (data is Map && data['address'] is Map) {
        final addr = data['address'] as Map;
        final area = addr['suburb'] ??
            addr['neighbourhood'] ??
            addr['village'] ??
            addr['town'] ??
            addr['road'];
        final city = addr['city'] ??
            addr['state_district'] ??
            addr['county'] ??
            addr['state'];

        if (area != null && city != null && area != city) {
          return '$area, $city';
        }
        if (city != null) return city.toString();
        if (area != null) return area.toString();
      }
    } catch (_) {
      // Fallback gracefully to coordinates if reverse geocoding is offline
    }
    return '${lat.toStringAsFixed(3)}, ${lng.toStringAsFixed(3)}';
  }
}

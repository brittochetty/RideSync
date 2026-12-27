import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../domain/convoy_repository.dart';

/// Concrete implementation of [IConvoyRepository] backed by Node.js `/api/rides` & `/api/maps`.
class ConvoyRepositoryImpl implements IConvoyRepository {
  final ApiClient _apiClient;

  ConvoyRepositoryImpl(this._apiClient);

  @override
  Future<List<ConvoyRide>> fetchAvailableRides() async {
    try {
      final res = await _apiClient.dio.get('/rides');
      final list = res.data as List<dynamic>;
      return list
          .map((item) => ConvoyRide.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<ConvoyRide> createRide({
    required String title,
    required String destinationName,
    double destinationLat = 0,
    double destinationLng = 0,
    required String mode,
    String? vehicleId,
  }) async {
    try {
      final res = await _apiClient.dio.post(
        '/rides/create',
        data: {
          'title': title.trim(),
          'mode': mode.toLowerCase(),
          if (vehicleId != null && vehicleId.isNotEmpty) 'vehicleId': vehicleId,
          'destination': {
            'name': destinationName.trim(),
            'latitude': destinationLat,
            'longitude': destinationLng,
          },
        },
      );
      return ConvoyRide.fromJson(res.data['ride'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<ConvoyRide> joinRide({
    required String rideCode,
    String? vehicleId,
  }) async {
    try {
      final res = await _apiClient.dio.post(
        '/rides/join',
        data: {
          'rideCode': rideCode.trim().toUpperCase(),
          if (vehicleId != null && vehicleId.isNotEmpty) 'vehicleId': vehicleId,
        },
      );
      return ConvoyRide.fromJson(res.data['ride'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<ConvoyRide> fetchRideDetails(String rideCode) async {
    try {
      final res =
          await _apiClient.dio.get('/rides/${rideCode.trim().toUpperCase()}');
      return ConvoyRide.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<ConvoyRide> updateRideStatus({
    required String rideCode,
    required String status,
  }) async {
    try {
      final res = await _apiClient.dio.patch(
        '/rides/${rideCode.trim().toUpperCase()}/status',
        data: {'status': status},
      );
      return ConvoyRide.fromJson(res.data['ride'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<List<PlaceSuggestion>> searchPlaces(String query) async {
    try {
      final res = await _apiClient.dio.get(
        '/maps/search',
        queryParameters: {'query': query},
      );
      final list = res.data as List<dynamic>;
      return list
          .map((e) => PlaceSuggestion.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<RoadRoutePlan> fetchRoadRoute({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
  }) async {
    try {
      final res = await _apiClient.dio.get(
        '/maps/route',
        queryParameters: {
          'fromLat': fromLat,
          'fromLng': fromLng,
          'toLat': toLat,
          'toLng': toLng,
        },
      );
      return RoadRoutePlan.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<void> sendLocationHttp({
    required String rideCode,
    required double latitude,
    required double longitude,
    required double speedKmh,
  }) async {
    try {
      await _apiClient.dio.post(
        '/rides/${rideCode.trim().toUpperCase()}/location',
        data: {
          'latitude': latitude,
          'longitude': longitude,
          'speed': speedKmh,
        },
      );
    } catch (_) {
      // Non-fatal fallback
    }
  }

  @override
  Future<List<ConvoyRider>> fetchLiveRidersHttp(String rideCode) async {
    try {
      final res = await _apiClient.dio
          .get('/rides/${rideCode.trim().toUpperCase()}/live');
      final ridersRaw = (res.data['riders'] as List?) ?? const [];
      return ridersRaw
          .whereType<Map<String, dynamic>>()
          .map(ConvoyRider.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }
}

/// Dependency Injection provider for [IConvoyRepository].
final convoyRepositoryProvider = Provider<IConvoyRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return ConvoyRepositoryImpl(client);
});

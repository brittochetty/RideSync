import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../domain/convoy_repository.dart';

/// Concrete implementation of [IConvoyRepository] backed by Node.js `/api/rides`.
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
      final res = await _apiClient.dio.get('/rides/${rideCode.trim().toUpperCase()}');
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
}

/// Dependency Injection provider for [IConvoyRepository].
final convoyRepositoryProvider = Provider<IConvoyRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return ConvoyRepositoryImpl(client);
});

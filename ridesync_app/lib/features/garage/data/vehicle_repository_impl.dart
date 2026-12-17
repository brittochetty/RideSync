import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../domain/vehicle_repository.dart';

/// Concrete implementation of [IVehicleRepository] backed by Node.js `/api/vehicles`.
class VehicleRepositoryImpl implements IVehicleRepository {
  final ApiClient _apiClient;

  VehicleRepositoryImpl(this._apiClient);

  @override
  Future<List<Vehicle>> fetchVehicles() async {
    try {
      final res = await _apiClient.dio.get('/vehicles');
      final list = res.data as List<dynamic>;
      return list
          .map((item) => Vehicle.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<Vehicle> addVehicle(Vehicle vehicle) async {
    try {
      final res = await _apiClient.dio.post(
        '/vehicles',
        data: vehicle.toPayload(),
      );
      return Vehicle.fromJson(res.data['vehicle'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<Vehicle> updateVehicle(String id, Vehicle vehicle) async {
    try {
      final res = await _apiClient.dio.put(
        '/vehicles/$id',
        data: vehicle.toPayload(),
      );
      return Vehicle.fromJson(res.data['vehicle'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<void> deleteVehicle(String id) async {
    try {
      await _apiClient.dio.delete('/vehicles/$id');
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<List<VehicleSpec>> fetchSpecsCatalog(String type) async {
    try {
      final res = await _apiClient.dio.get(
        '/vehicles/specs-catalog',
        queryParameters: {'type': type},
      );
      final list = res.data as List<dynamic>;
      return list
          .map((item) => VehicleSpec.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }
}

/// Dependency Injection provider for [IVehicleRepository].
final vehicleRepositoryProvider = Provider<IVehicleRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return VehicleRepositoryImpl(client);
});

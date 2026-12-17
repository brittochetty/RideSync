import 'package:flutter_test/flutter_test.dart';
import 'package:ridesync_app/core/error/failures.dart';
import 'package:ridesync_app/features/garage/domain/vehicle_repository.dart';
import 'package:ridesync_app/features/garage/presentation/vehicle_controller.dart';

/// Mock implementation of [IVehicleRepository] for isolated unit testing.
class MockVehicleRepository implements IVehicleRepository {
  bool shouldFail = false;
  final List<Vehicle> _store = [
    const Vehicle(
      id: 'v1',
      type: 'bike',
      make: 'Royal Enfield',
      model: 'Classic 350',
      registrationNumber: 'MH02AB1234',
      isPrimary: true,
    ),
  ];

  @override
  Future<List<Vehicle>> fetchVehicles() async {
    if (shouldFail) throw const ServerFailure('Failed to fetch garage');
    return List.unmodifiable(_store);
  }

  @override
  Future<Vehicle> addVehicle(Vehicle vehicle) async {
    if (shouldFail) throw const ValidationFailure('Duplicate registration');
    final created = Vehicle(
      id: 'v${_store.length + 1}',
      type: vehicle.type,
      make: vehicle.make,
      model: vehicle.model,
      registrationNumber: vehicle.registrationNumber,
      isPrimary: vehicle.isPrimary,
    );
    _store.add(created);
    return created;
  }

  @override
  Future<Vehicle> updateVehicle(String id, Vehicle vehicle) async {
    final idx = _store.indexWhere((v) => v.id == id);
    if (idx == -1) throw const ServerFailure('Not found');
    _store[idx] = vehicle;
    return vehicle;
  }

  @override
  Future<void> deleteVehicle(String id) async {
    _store.removeWhere((v) => v.id == id);
  }

  @override
  Future<List<VehicleSpec>> fetchSpecsCatalog(String type) async => const [];
}

void main() {
  late MockVehicleRepository mockRepo;
  late VehicleController controller;

  setUp(() {
    mockRepo = MockVehicleRepository();
    controller = VehicleController(mockRepo);
  });

  group('VehicleController Unit Tests', () {
    test('loadVehicles loads garage and selects primary vehicle', () async {
      await controller.loadVehicles();

      expect(controller.state.vehicles.length, 1);
      expect(controller.state.activeVehicle?.id, 'v1');
      expect(controller.state.errorMessage, null);
    });

    test('addVehicle appends vehicle and selects it', () async {
      const newBike = Vehicle(
        id: '',
        type: 'bike',
        make: 'KTM',
        model: 'Duke 390',
        registrationNumber: 'MH04XY9999',
      );

      final ok = await controller.addVehicle(newBike);

      expect(ok, true);
      expect(controller.state.vehicles.length, 2);
      expect(controller.state.activeVehicle?.model, 'Duke 390');
    });

    test('deleteVehicle removes item from garage', () async {
      await controller.loadVehicles();
      final ok = await controller.deleteVehicle('v1');

      expect(ok, true);
      expect(controller.state.vehicles, isEmpty);
    });

    test('loadVehicles failure sets errorMessage safely', () async {
      mockRepo.shouldFail = true;
      await controller.loadVehicles();

      expect(controller.state.errorMessage, 'Failed to fetch garage');
    });
  });
}

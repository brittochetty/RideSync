import 'package:flutter_test/flutter_test.dart';
import 'package:ridesync_app/core/error/failures.dart';
import 'package:ridesync_app/features/convoy/domain/convoy_repository.dart';
import 'package:ridesync_app/features/convoy/presentation/convoy_controller.dart';

/// Mock implementation of [IConvoyRepository] for unit testing.
class MockConvoyRepository implements IConvoyRepository {
  bool shouldFail = false;

  final ConvoyRide _sampleRide = const ConvoyRide(
    id: 'r1',
    rideCode: 'ABC123',
    title: 'Dawn Coast Ride',
    createdBy: 'u1',
    mode: 'bike',
    stragglerThresholdKm: 5.0,
    destinationName: 'Lonavala Tiger Point',
    status: 'waiting',
    riders: [
      ConvoyRider(
        userId: 'u1',
        name: 'Britto',
        role: 'leader',
        vehicleLabel: 'Royal Enfield Classic 350 (MH02AB1234)',
      ),
    ],
  );

  @override
  Future<List<ConvoyRide>> fetchAvailableRides() async {
    if (shouldFail) throw const ServerFailure('Failed to load rides');
    return [_sampleRide];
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
    if (shouldFail) throw const ValidationFailure('Destination required');
    return ConvoyRide(
      id: 'r2',
      rideCode: 'XYZ789',
      title: title,
      createdBy: 'u1',
      mode: mode,
      stragglerThresholdKm: mode == 'cycle' ? 1.0 : (mode == 'car' ? 8.0 : 5.0),
      destinationName: destinationName,
      destinationLat: destinationLat,
      destinationLng: destinationLng,
      status: 'waiting',
      riders: const [
        ConvoyRider(userId: 'u1', name: 'Britto', role: 'leader'),
      ],
    );
  }

  @override
  Future<List<PlaceSuggestion>> searchPlaces(String query) async => const [];

  @override
  Future<RoadRoutePlan> fetchRoadRoute({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
  }) async =>
      const RoadRoutePlan(
        provider: 'osrm',
        totalDistanceKm: 10,
        estimatedDurationMinutes: 20,
        coordinates: [],
        steps: [],
      );

  @override
  Future<void> sendLocationHttp({
    required String rideCode,
    required double latitude,
    required double longitude,
    required double speedKmh,
  }) async {}

  @override
  Future<List<ConvoyRider>> fetchLiveRidersHttp(String rideCode) async =>
      const [];

  @override
  Future<ConvoyRide> joinRide({
    required String rideCode,
    String? vehicleId,
  }) async {
    if (shouldFail) throw const AuthFailure('Ride not found', 404);
    return _sampleRide;
  }

  @override
  Future<ConvoyRide> fetchRideDetails(String rideCode) async => _sampleRide;

  @override
  Future<ConvoyRide> updateRideStatus({
    required String rideCode,
    required String status,
  }) async {
    return ConvoyRide(
      id: _sampleRide.id,
      rideCode: _sampleRide.rideCode,
      title: _sampleRide.title,
      createdBy: _sampleRide.createdBy,
      mode: _sampleRide.mode,
      stragglerThresholdKm: _sampleRide.stragglerThresholdKm,
      destinationName: _sampleRide.destinationName,
      status: status,
      riders: _sampleRide.riders,
    );
  }
}

void main() {
  late MockConvoyRepository mockRepo;
  late ConvoyController controller;

  setUp(() {
    mockRepo = MockConvoyRepository();
    controller = ConvoyController(mockRepo);
  });

  group('ConvoyController Unit Tests', () {
    test('loadAvailableRides populates availableRides', () async {
      await controller.loadAvailableRides();

      expect(controller.state.availableRides.length, 1);
      expect(controller.state.availableRides.first.rideCode, 'ABC123');
      expect(controller.state.errorMessage, null);
    });

    test('createRide creates convoy with vehicle and sets activeRide', () async {
      final ride = await controller.createRide(
        title: 'Sunday Ride',
        destinationName: 'Alibaug',
        mode: 'bike',
        vehicleId: 'v1',
      );

      expect(ride?.rideCode, 'XYZ789');
      expect(controller.state.activeRide?.destinationName, 'Alibaug');
      expect(controller.state.availableRides.first.rideCode, 'XYZ789');
    });

    test('joinRide failure captures error message cleanly', () async {
      mockRepo.shouldFail = true;
      final ride = await controller.joinRide(rideCode: 'BAD999');

      expect(ride, null);
      expect(controller.state.errorMessage, 'Ride not found');
    });

    test('updateStatus transitions convoy status', () async {
      final ok = await controller.updateStatus('ABC123', 'active');

      expect(ok, true);
      expect(controller.state.activeRide?.status, 'active');
    });
  });
}

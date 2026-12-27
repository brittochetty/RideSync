import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridesync_app/core/location/location_service.dart';
import 'package:ridesync_app/features/convoy/domain/convoy_repository.dart';
import 'package:ridesync_app/features/convoy/domain/convoy_socket_service.dart';
import 'package:ridesync_app/features/convoy/presentation/live_hud_controller.dart';
import 'convoy_controller_test.dart';

class MockConvoySocketService implements IConvoySocketService {
  final _locCtrl = StreamController<LiveRiderLocation>.broadcast();
  final _reactCtrl = StreamController<RiderReactionEvent>.broadcast();
  final _countCtrl = StreamController<int>.broadcast();

  String? lastReactionSent;
  bool connected = false;

  @override
  Stream<LiveRiderLocation> get locationStream => _locCtrl.stream;

  @override
  Stream<RiderReactionEvent> get reactionStream => _reactCtrl.stream;

  @override
  Stream<int> get riderCountStream => _countCtrl.stream;

  @override
  bool get isConnected => connected;

  void emitIncomingLocation(LiveRiderLocation loc) => _locCtrl.add(loc);

  @override
  void connectAndJoin(String rideCode) {
    connected = true;
  }

  @override
  void emitLocation({
    required String rideCode,
    required String userId,
    required String name,
    required String role,
    required double latitude,
    required double longitude,
    required double speedKmh,
  }) {}

  @override
  void emitReaction({
    required String rideCode,
    required String userId,
    required String name,
    required String reaction,
  }) {
    lastReactionSent = reaction;
  }

  @override
  void disconnect() {
    connected = false;
  }
}

class MockLocationService implements ILocationService {
  @override
  Future<bool> ensurePermission() async => true;

  @override
  Future<LocationSnapshot> getCurrentLocation() async => LocationSnapshot(
        latitude: 19.1860,
        longitude: 72.8484,
        accuracyMeters: 10,
        displayName: 'Malad, Mumbai',
        updatedAt: DateTime.now(),
      );

  @override
  Stream<LocationSnapshot> watchLocation({int distanceFilterMeters = 300}) =>
      const Stream.empty();
}

void main() {
  late MockConvoySocketService mockSocket;
  late MockLocationService mockLocation;
  late MockConvoyRepository mockRepo;
  late LiveHudController controller;

  setUp(() {
    mockSocket = MockConvoySocketService();
    mockLocation = MockLocationService();
    mockRepo = MockConvoyRepository();
    controller = LiveHudController(mockSocket, mockLocation, mockRepo);
  });

  group('LiveHudController Unit Tests', () {
    test('start connects WebSocket and broadcasts local GPS position', () async {
      const ride = ConvoyRide(
        id: 'r1',
        rideCode: 'ABC123',
        title: 'Coast Ride',
        createdBy: 'u1',
        mode: 'bike',
        stragglerThresholdKm: 5.0,
        destinationName: 'Lonavala',
        status: 'active',
      );

      await controller.start(
        ride: ride,
        userId: 'u1',
        userName: 'Britto',
        userRole: 'leader',
      );

      expect(mockSocket.connected, true);
      expect(controller.state.myLatitude, 19.1860);
    });

    test('triggers stragglerAlert when another rider exceeds threshold', () async {
      const ride = ConvoyRide(
        id: 'r1',
        rideCode: 'ABC123',
        title: 'Coast Ride',
        createdBy: 'u1',
        mode: 'bike',
        stragglerThresholdKm: 5.0,
        destinationName: 'Lonavala',
        status: 'active',
      );

      await controller.start(
        ride: ride,
        userId: 'u1',
        userName: 'Britto',
        userRole: 'leader',
      );

      mockSocket.emitIncomingLocation(
        LiveRiderLocation(
          userId: 'u2',
          name: 'Aryan',
          role: 'member',
          latitude: 19.0500,
          longitude: 72.8484,
          updatedAt: DateTime.now(),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(controller.state.stragglerAlert, contains('Aryan'));
    });

    test('sendReaction forwards 1-tap reaction through WebSocket', () async {
      const ride = ConvoyRide(
        id: 'r1',
        rideCode: 'ABC123',
        title: 'Coast Ride',
        createdBy: 'u1',
        mode: 'bike',
        stragglerThresholdKm: 5.0,
        destinationName: 'Lonavala',
        status: 'active',
      );

      await controller.start(
        ride: ride,
        userId: 'u1',
        userName: 'Britto',
        userRole: 'leader',
        watchOnly: true,
      );

      controller.sendReaction('Need Fuel ⛽');
      expect(mockSocket.lastReactionSent, 'Need Fuel ⛽');
    });
  });
}

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/location/location_controller.dart';
import '../../../core/location/location_service.dart';
import '../data/convoy_repository_impl.dart';
import '../domain/convoy_repository.dart';
import '../domain/convoy_socket_service.dart';

/// Immutable state for the Live Convoy Map & In-Ride Cockpit HUD.
class LiveHudState {
  final Map<String, LiveRiderLocation> riderLocations;
  final double? myLatitude;
  final double? myLongitude;
  final double mySpeedKmh;
  final int onlineCount;
  final bool isSocketConnected;
  final String? stragglerAlert;
  final RiderReactionEvent? latestReaction;
  final RoadRoutePlan? routePlan;
  final int currentStepIndex;

  const LiveHudState({
    this.riderLocations = const {},
    this.myLatitude,
    this.myLongitude,
    this.mySpeedKmh = 0,
    this.onlineCount = 1,
    this.isSocketConnected = false,
    this.stragglerAlert,
    this.latestReaction,
    this.routePlan,
    this.currentStepIndex = 0,
  });

  /// Returns the active turn-by-turn instruction step, if available.
  RouteStep? get activeStep {
    final steps = routePlan?.steps;
    if (steps == null || steps.isEmpty) return null;
    if (currentStepIndex >= steps.length) return steps.last;
    return steps[currentStepIndex];
  }

  LiveHudState copyWith({
    Map<String, LiveRiderLocation>? riderLocations,
    double? myLatitude,
    double? myLongitude,
    double? mySpeedKmh,
    int? onlineCount,
    bool? isSocketConnected,
    String? stragglerAlert,
    bool clearStraggler = false,
    RiderReactionEvent? latestReaction,
    RoadRoutePlan? routePlan,
    int? currentStepIndex,
  }) {
    return LiveHudState(
      riderLocations: riderLocations ?? this.riderLocations,
      myLatitude: myLatitude ?? this.myLatitude,
      myLongitude: myLongitude ?? this.myLongitude,
      mySpeedKmh: mySpeedKmh ?? this.mySpeedKmh,
      onlineCount: onlineCount ?? this.onlineCount,
      isSocketConnected: isSocketConnected ?? this.isSocketConnected,
      stragglerAlert:
          clearStraggler ? null : (stragglerAlert ?? this.stragglerAlert),
      latestReaction: latestReaction ?? this.latestReaction,
      routePlan: routePlan ?? this.routePlan,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
    );
  }
}

/// Coordinates real-time Hybrid WebSocket + HTTP fallback telemetry,
/// cached road routing, turn-by-turn progress, and straggler detection.
class LiveHudController extends StateNotifier<LiveHudState> {
  final IConvoySocketService _socketService;
  final ILocationService _locationService;
  final IConvoyRepository _repository;

  StreamSubscription<LiveRiderLocation>? _locSub;
  StreamSubscription<RiderReactionEvent>? _reactSub;
  StreamSubscription<int>? _countSub;
  StreamSubscription<LocationSnapshot>? _gpsSub;
  Timer? _httpFallbackTimer;

  ConvoyRide? _ride;
  String _userId = '';
  String _userName = 'Rider';
  String _userRole = 'member';
  bool _watchOnly = false;
  bool _routeRequested = false;

  LiveHudController(
    this._socketService,
    this._locationService,
    this._repository,
  ) : super(const LiveHudState());

  /// Starts real-time HUD session. Set [watchOnly] to true for Family Watch.
  Future<void> start({
    required ConvoyRide ride,
    required String userId,
    required String userName,
    required String userRole,
    bool watchOnly = false,
  }) async {
    _ride = ride;
    _userId = userId;
    _userName = userName;
    _userRole = userRole;
    _watchOnly = watchOnly;
    _routeRequested = false;

    _socketService.connectAndJoin(ride.rideCode);

    await _locSub?.cancel();
    _locSub = _socketService.locationStream.listen((riderLoc) {
      final updated = Map<String, LiveRiderLocation>.from(state.riderLocations);
      updated[riderLoc.userId] = riderLoc;
      state = state.copyWith(
        riderLocations: updated,
        isSocketConnected: _socketService.isConnected,
      );
      _evaluateStraggler(updated);
    });

    await _reactSub?.cancel();
    _reactSub = _socketService.reactionStream.listen((event) {
      state = state.copyWith(latestReaction: event);
    });

    await _countSub?.cancel();
    _countSub = _socketService.riderCountStream.listen((count) {
      state = state.copyWith(
        onlineCount: count,
        isSocketConnected: _socketService.isConnected,
      );
    });

    // Hybrid HTTP fallback timer every 5s when WebSocket is down (patchy 4G/tunnels)
    _httpFallbackTimer?.cancel();
    _httpFallbackTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _runHybridFallbackSync();
    });

    if (!watchOnly) {
      await _startGpsBroadcast();
    }
  }

  Future<void> _runHybridFallbackSync() async {
    final ride = _ride;
    if (ride == null) return;
    final wsConnected = _socketService.isConnected;
    if (state.isSocketConnected != wsConnected) {
      state = state.copyWith(isSocketConnected: wsConnected);
    }
    if (wsConnected) return;

    // Push own position via HTTPS if not watch-only
    if (!_watchOnly && state.myLatitude != null && state.myLongitude != null) {
      await _repository.sendLocationHttp(
        rideCode: ride.rideCode,
        latitude: state.myLatitude!,
        longitude: state.myLongitude!,
        speedKmh: state.mySpeedKmh,
      );
    }

    // Fetch latest rider dots via HTTPS
    final riders = await _repository.fetchLiveRidersHttp(ride.rideCode);
    if (riders.isEmpty) return;
    final updated = Map<String, LiveRiderLocation>.from(state.riderLocations);
    for (final r in riders) {
      if (r.latitude != 0 && r.longitude != 0 && r.userId != _userId) {
        updated[r.userId] = LiveRiderLocation(
          userId: r.userId,
          name: r.name,
          role: r.role,
          latitude: r.latitude,
          longitude: r.longitude,
          speedKmh: r.speed,
          updatedAt: DateTime.now(),
        );
      }
    }
    state = state.copyWith(riderLocations: updated);
    _evaluateStraggler(updated);
  }

  Future<void> _startGpsBroadcast() async {
    try {
      final granted = await _locationService.ensurePermission();
      if (!granted) return;

      final initial = await _locationService.getCurrentLocation();
      _onLocalPosition(initial);

      await _gpsSub?.cancel();
      _gpsSub = _locationService
          .watchLocation(distanceFilterMeters: 15)
          .listen(_onLocalPosition);
    } catch (_) {
      // Fail gracefully if GPS unavailable
    }
  }

  void _onLocalPosition(LocationSnapshot snap) {
    state = state.copyWith(
      myLatitude: snap.latitude,
      myLongitude: snap.longitude,
    );

    final ride = _ride;
    if (ride == null) return;

    // Fetch road route + turn-by-turn steps ONCE when GPS locks (0 hits per turn)
    if (!_routeRequested && ride.hasDestinationCoordinates) {
      _routeRequested = true;
      _loadRoadRoute(
        fromLat: snap.latitude,
        fromLng: snap.longitude,
        toLat: ride.destinationLat,
        toLng: ride.destinationLng,
      );
    } else {
      _advanceTurnStepIfReached(snap.latitude, snap.longitude);
    }

    if (_socketService.isConnected) {
      _socketService.emitLocation(
        rideCode: ride.rideCode,
        userId: _userId,
        name: _userName,
        role: _userRole,
        latitude: snap.latitude,
        longitude: snap.longitude,
        speedKmh: state.mySpeedKmh,
      );
    }
  }

  Future<void> _loadRoadRoute({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
  }) async {
    try {
      final plan = await _repository.fetchRoadRoute(
        fromLat: fromLat,
        fromLng: fromLng,
        toLat: toLat,
        toLng: toLng,
      );
      state = state.copyWith(routePlan: plan, currentStepIndex: 0);
    } catch (_) {
      // Non-fatal: map markers still work even if route API is temporarily down
    }
  }

  void _advanceTurnStepIfReached(double lat, double lng) {
    final steps = state.routePlan?.steps;
    if (steps == null || state.currentStepIndex >= steps.length - 1) return;

    final nextStep = steps[state.currentStepIndex + 1];
    final distKm = haversineKm(lat, lng, nextStep.latitude, nextStep.longitude);
    if (distKm < 0.05) {
      state = state.copyWith(currentStepIndex: state.currentStepIndex + 1);
    }
  }

  /// Sends a 1-tap glove-friendly status reaction to the convoy.
  void sendReaction(String reaction) {
    final ride = _ride;
    if (ride == null) return;
    _socketService.emitReaction(
      rideCode: ride.rideCode,
      userId: _userId,
      name: _userName,
      reaction: reaction,
    );
  }

  void _evaluateStraggler(Map<String, LiveRiderLocation> riders) {
    final ride = _ride;
    if (ride == null || state.myLatitude == null || state.myLongitude == null) {
      return;
    }
    final threshold = ride.stragglerThresholdKm;
    for (final r in riders.values) {
      if (r.userId == _userId) continue;
      final distKm = haversineKm(
        state.myLatitude!,
        state.myLongitude!,
        r.latitude,
        r.longitude,
      );
      if (distKm > threshold) {
        state = state.copyWith(
          stragglerAlert:
              '${r.name} is ${distKm.toStringAsFixed(1)} km away (> ${threshold.toStringAsFixed(0)} km limit)',
        );
        return;
      }
    }
    state = state.copyWith(clearStraggler: true);
  }

  /// Calculates great-circle distance in kilometers between two GPS coordinates.
  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  @override
  void dispose() {
    _httpFallbackTimer?.cancel();
    _locSub?.cancel();
    _reactSub?.cancel();
    _countSub?.cancel();
    _gpsSub?.cancel();
    _socketService.disconnect();
    super.dispose();
  }
}

/// Auto-disposing Riverpod provider for the Live Convoy HUD.
final liveHudProvider =
    StateNotifierProvider.autoDispose<LiveHudController, LiveHudState>((ref) {
  final socket = ref.watch(convoySocketServiceProvider);
  final location = ref.watch(locationServiceProvider);
  final repo = ref.watch(convoyRepositoryProvider);
  return LiveHudController(socket, location, repo);
});

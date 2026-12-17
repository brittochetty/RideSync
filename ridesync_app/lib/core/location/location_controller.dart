import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'location_service.dart';

/// Immutable UI state for live rider location in the dashboard top bar.
class LocationState {
  final String displayName;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final bool isTracking;
  final bool permissionDenied;
  final bool isLoading;

  const LocationState({
    this.displayName = 'Detecting location...',
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.isTracking = false,
    this.permissionDenied = false,
    this.isLoading = true,
  });

  LocationState copyWith({
    String? displayName,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    bool? isTracking,
    bool? permissionDenied,
    bool? isLoading,
  }) {
    return LocationState(
      displayName: displayName ?? this.displayName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      isTracking: isTracking ?? this.isTracking,
      permissionDenied: permissionDenied ?? this.permissionDenied,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Manages real-time GPS streaming and automatic location updates.
class LocationController extends StateNotifier<LocationState> {
  final ILocationService _locationService;
  StreamSubscription<LocationSnapshot>? _subscription;

  LocationController(this._locationService) : super(const LocationState()) {
    startTracking();
  }

  /// Requests permission, fetches initial position, and subscribes to live movement.
  Future<void> startTracking() async {
    state = state.copyWith(isLoading: true, permissionDenied: false);
    try {
      final granted = await _locationService.ensurePermission();
      if (!granted) {
        state = state.copyWith(
          displayName: 'Enable Location',
          permissionDenied: true,
          isTracking: false,
          isLoading: false,
        );
        return;
      }

      final initial = await _locationService.getCurrentLocation();
      _applySnapshot(initial);

      await _subscription?.cancel();
      _subscription = _locationService
          .watchLocation(distanceFilterMeters: 300)
          .listen(
            _applySnapshot,
            onError: (_) {
              state = state.copyWith(isTracking: false, isLoading: false);
            },
          );
    } catch (_) {
      state = state.copyWith(
        displayName: 'Location Unavailable',
        isTracking: false,
        isLoading: false,
      );
    }
  }

  /// Forces an immediate GPS refresh.
  Future<void> refreshNow() async {
    await startTracking();
  }

  void _applySnapshot(LocationSnapshot snap) {
    state = state.copyWith(
      displayName: snap.displayName,
      latitude: snap.latitude,
      longitude: snap.longitude,
      accuracyMeters: snap.accuracyMeters,
      isTracking: true,
      permissionDenied: false,
      isLoading: false,
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

/// Dependency Injection provider for [ILocationService].
final locationServiceProvider = Provider<ILocationService>((ref) {
  return LocationServiceImpl();
});

/// Riverpod provider exposing live auto-updating [LocationState].
final locationProvider =
    StateNotifierProvider<LocationController, LocationState>((ref) {
  final service = ref.watch(locationServiceProvider);
  return LocationController(service);
});

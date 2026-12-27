import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/convoy_repository_impl.dart';
import '../data/convoy_state.dart';
import '../domain/convoy_repository.dart';

/// StateNotifier orchestrating convoy creation, joining, listing, and status updates.
class ConvoyController extends StateNotifier<ConvoyState> {
  final IConvoyRepository _repository;

  ConvoyController(this._repository) : super(const ConvoyState());

  /// Loads active and waiting convoys for "Available Rides Near You".
  Future<void> loadAvailableRides() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final rides = await _repository.fetchAvailableRides();
      state = state.copyWith(availableRides: rides, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  /// Creates a new convoy attached to the user's selected registered vehicle.
  Future<ConvoyRide?> createRide({
    required String title,
    required String destinationName,
    double destinationLat = 0,
    double destinationLng = 0,
    required String mode,
    String? vehicleId,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final ride = await _repository.createRide(
        title: title,
        destinationName: destinationName,
        destinationLat: destinationLat,
        destinationLng: destinationLng,
        mode: mode,
        vehicleId: vehicleId,
      );
      state = state.copyWith(
        activeRide: ride,
        availableRides: [ride, ...state.availableRides],
        isSubmitting: false,
      );
      return ride;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return null;
    }
  }

  /// Searches places via backend `/api/maps/search` (MapmyIndia-ready + OSM fallback).
  Future<List<PlaceSuggestion>> searchPlaces(String query) {
    return _repository.searchPlaces(query);
  }

  /// Joins an existing convoy by 6-digit ride code with optional vehicle selection.
  Future<ConvoyRide?> joinRide({
    required String rideCode,
    String? vehicleId,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final ride = await _repository.joinRide(
        rideCode: rideCode,
        vehicleId: vehicleId,
      );
      state = state.copyWith(activeRide: ride, isSubmitting: false);
      return ride;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return null;
    }
  }

  /// Refreshes details of the active convoy lobby.
  Future<void> refreshRide(String rideCode) async {
    try {
      final ride = await _repository.fetchRideDetails(rideCode);
      state = state.copyWith(activeRide: ride);
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  /// Updates ride status ('active' or 'completed') — leader only.
  Future<bool> updateStatus(String rideCode, String status) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final ride = await _repository.updateRideStatus(
        rideCode: rideCode,
        status: status,
      );
      state = state.copyWith(activeRide: ride, isSubmitting: false);
      await loadAvailableRides();
      return true;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return false;
    }
  }
}

/// Riverpod provider for [ConvoyController].
final convoyProvider =
    StateNotifierProvider<ConvoyController, ConvoyState>((ref) {
  final repo = ref.watch(convoyRepositoryProvider);
  return ConvoyController(repo);
});

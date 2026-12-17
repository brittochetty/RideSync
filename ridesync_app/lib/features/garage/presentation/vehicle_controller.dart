import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/vehicle_repository_impl.dart';
import '../data/vehicle_state.dart';
import '../domain/vehicle_repository.dart';

/// StateNotifier managing Garage vehicles (load, add, update, set primary, delete).
class VehicleController extends StateNotifier<VehicleState> {
  final IVehicleRepository _repository;

  VehicleController(this._repository) : super(const VehicleState());

  /// Loads all registered vehicles for the logged-in user.
  Future<void> loadVehicles() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await _repository.fetchVehicles();
      String? nextSelected = state.selectedVehicleId;
      if (nextSelected == null || !list.any((v) => v.id == nextSelected)) {
        final primary = list.where((v) => v.isPrimary).toList();
        nextSelected = primary.isNotEmpty
            ? primary.first.id
            : (list.isNotEmpty ? list.first.id : null);
      }
      state = state.copyWith(
        vehicles: list,
        selectedVehicleId: nextSelected,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  /// Selects a vehicle in the circular garage row.
  void selectVehicle(String id) {
    state = state.copyWith(selectedVehicleId: id);
  }

  /// Registers and saves a new vehicle, then refreshes garage list.
  Future<bool> addVehicle(Vehicle vehicle) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final created = await _repository.addVehicle(vehicle);
      await loadVehicles();
      state = state.copyWith(
        selectedVehicleId: created.id,
        isSaving: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Updates an existing vehicle (including setting it as primary).
  Future<bool> updateVehicle(String id, Vehicle vehicle) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await _repository.updateVehicle(id, vehicle);
      await loadVehicles();
      state = state.copyWith(isSaving: false);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Deletes a vehicle from the garage.
  Future<bool> deleteVehicle(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await _repository.deleteVehicle(id);
      await loadVehicles();
      state = state.copyWith(isSaving: false);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Fetches curated quick-pick specs for [type].
  Future<List<VehicleSpec>> getSpecsCatalog(String type) {
    return _repository.fetchSpecsCatalog(type);
  }
}

/// Riverpod provider for [VehicleController].
final vehicleProvider =
    StateNotifierProvider<VehicleController, VehicleState>((ref) {
  final repo = ref.watch(vehicleRepositoryProvider);
  return VehicleController(repo);
});

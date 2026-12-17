import '../domain/vehicle_repository.dart';

/// Immutable state for the Garage module.
class VehicleState {
  final List<Vehicle> vehicles;
  final String? selectedVehicleId;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  const VehicleState({
    this.vehicles = const [],
    this.selectedVehicleId,
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
  });

  /// Returns the currently selected vehicle, or the primary vehicle, or first.
  Vehicle? get activeVehicle {
    if (vehicles.isEmpty) return null;
    if (selectedVehicleId != null) {
      for (final v in vehicles) {
        if (v.id == selectedVehicleId) return v;
      }
    }
    for (final v in vehicles) {
      if (v.isPrimary) return v;
    }
    return vehicles.first;
  }

  VehicleState copyWith({
    List<Vehicle>? vehicles,
    String? selectedVehicleId,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VehicleState(
      vehicles: vehicles ?? this.vehicles,
      selectedVehicleId: selectedVehicleId ?? this.selectedVehicleId,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

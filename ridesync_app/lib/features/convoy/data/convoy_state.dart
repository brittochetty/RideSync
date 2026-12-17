import '../domain/convoy_repository.dart';

/// Immutable state for the Convoy & Ride Management module.
class ConvoyState {
  final List<ConvoyRide> availableRides;
  final ConvoyRide? activeRide;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;

  const ConvoyState({
    this.availableRides = const [],
    this.activeRide,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  ConvoyState copyWith({
    List<ConvoyRide>? availableRides,
    ConvoyRide? activeRide,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ConvoyState(
      availableRides: availableRides ?? this.availableRides,
      activeRide: activeRide ?? this.activeRide,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

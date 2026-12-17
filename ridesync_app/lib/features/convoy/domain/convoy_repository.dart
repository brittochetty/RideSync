/// Domain entity representing a rider participating in a convoy.
class ConvoyRider {
  final String userId;
  final String name;
  final String role; // 'leader' | 'sweeper' | 'member'
  final String vehicleLabel;
  final double speed;

  const ConvoyRider({
    required this.userId,
    required this.name,
    this.role = 'member',
    this.vehicleLabel = '',
    this.speed = 0,
  });

  factory ConvoyRider.fromJson(Map<String, dynamic> json) {
    final userField = json['user'];
    final String parsedUserId;
    String parsedName = (json['name'] ?? '').toString();
    if (userField is Map) {
      parsedUserId = (userField['_id'] ?? userField['id'] ?? '').toString();
      if (parsedName.isEmpty) {
        parsedName = (userField['name'] ?? 'Rider').toString();
      }
    } else {
      parsedUserId = (userField ?? '').toString();
    }

    return ConvoyRider(
      userId: parsedUserId,
      name: parsedName.isEmpty ? 'Rider' : parsedName,
      role: (json['role'] ?? 'member').toString(),
      vehicleLabel: (json['vehicleLabel'] ?? '').toString(),
      speed: (json['speed'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Domain entity representing a Convoy Ride.
class ConvoyRide {
  final String id;
  final String rideCode;
  final String title;
  final String createdBy;
  final String mode; // 'cycle' | 'bike' | 'car'
  final double stragglerThresholdKm;
  final String destinationName;
  final String status; // 'waiting' | 'active' | 'completed'
  final List<ConvoyRider> riders;

  const ConvoyRide({
    required this.id,
    required this.rideCode,
    required this.title,
    required this.createdBy,
    required this.mode,
    required this.stragglerThresholdKm,
    required this.destinationName,
    required this.status,
    this.riders = const [],
  });

  factory ConvoyRide.fromJson(Map<String, dynamic> json) {
    final dest = (json['destination'] as Map?) ?? {};
    final ridersRaw = (json['riders'] as List?) ?? const [];
    return ConvoyRide(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      rideCode: (json['rideCode'] ?? '').toString(),
      title: (json['title'] ?? 'Convoy Tour').toString(),
      createdBy: (json['createdBy'] ?? '').toString(),
      mode: (json['mode'] ?? 'bike').toString(),
      stragglerThresholdKm:
          (json['stragglerThresholdKm'] as num?)?.toDouble() ?? 5.0,
      destinationName: (dest['name'] ?? 'Destination TBD').toString(),
      status: (json['status'] ?? 'waiting').toString(),
      riders: ridersRaw
          .whereType<Map<String, dynamic>>()
          .map(ConvoyRider.fromJson)
          .toList(),
    );
  }
}

/// Abstract repository contract for Convoy / Ride operations.
abstract class IConvoyRepository {
  Future<List<ConvoyRide>> fetchAvailableRides();
  Future<ConvoyRide> createRide({
    required String title,
    required String destinationName,
    required String mode,
    String? vehicleId,
  });
  Future<ConvoyRide> joinRide({
    required String rideCode,
    String? vehicleId,
  });
  Future<ConvoyRide> fetchRideDetails(String rideCode);
  Future<ConvoyRide> updateRideStatus({
    required String rideCode,
    required String status,
  });
}

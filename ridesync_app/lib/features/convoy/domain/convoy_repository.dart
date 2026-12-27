/// Searchable place suggestion returned by `/api/maps/search`.
class PlaceSuggestion {
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String provider;

  const PlaceSuggestion({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.provider = 'osm',
  });

  factory PlaceSuggestion.fromJson(Map<String, dynamic> json) {
    return PlaceSuggestion(
      name: (json['name'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      provider: (json['provider'] ?? 'osm').toString(),
    );
  }
}

/// Single turn-by-turn navigation instruction along a road route.
class RouteStep {
  final String instruction;
  final int distanceMeters;
  final double latitude;
  final double longitude;

  const RouteStep({
    required this.instruction,
    required this.distanceMeters,
    required this.latitude,
    required this.longitude,
  });

  factory RouteStep.fromJson(Map<String, dynamic> json) {
    return RouteStep(
      instruction: (json['instruction'] ?? 'Continue').toString(),
      distanceMeters: (json['distanceMeters'] as num?)?.toInt() ?? 0,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Lat/Lng point along a road polyline.
class RouteCoord {
  final double latitude;
  final double longitude;

  const RouteCoord(this.latitude, this.longitude);

  factory RouteCoord.fromJson(Map<String, dynamic> json) {
    return RouteCoord(
      (json['latitude'] as num?)?.toDouble() ?? 0,
      (json['longitude'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Full road route response from `/api/maps/route`.
class RoadRoutePlan {
  final String provider;
  final double totalDistanceKm;
  final int estimatedDurationMinutes;
  final List<RouteCoord> coordinates;
  final List<RouteStep> steps;

  const RoadRoutePlan({
    required this.provider,
    required this.totalDistanceKm,
    required this.estimatedDurationMinutes,
    required this.coordinates,
    required this.steps,
  });

  factory RoadRoutePlan.fromJson(Map<String, dynamic> json) {
    final coordsRaw = (json['coordinates'] as List?) ?? const [];
    final stepsRaw = (json['steps'] as List?) ?? const [];
    return RoadRoutePlan(
      provider: (json['provider'] ?? 'osrm').toString(),
      totalDistanceKm: (json['totalDistanceKm'] as num?)?.toDouble() ?? 0,
      estimatedDurationMinutes:
          (json['estimatedDurationMinutes'] as num?)?.toInt() ?? 0,
      coordinates: coordsRaw
          .whereType<Map<String, dynamic>>()
          .map(RouteCoord.fromJson)
          .toList(),
      steps: stepsRaw
          .whereType<Map<String, dynamic>>()
          .map(RouteStep.fromJson)
          .toList(),
    );
  }
}

/// Domain entity representing a rider participating in a convoy.
class ConvoyRider {
  final String userId;
  final String name;
  final String role; // 'leader' | 'sweeper' | 'member'
  final String vehicleLabel;
  final double speed;
  final double latitude;
  final double longitude;

  const ConvoyRider({
    required this.userId,
    required this.name,
    this.role = 'member',
    this.vehicleLabel = '',
    this.speed = 0,
    this.latitude = 0,
    this.longitude = 0,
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
      parsedUserId = (userField ?? json['userId'] ?? '').toString();
    }

    final loc = (json['location'] as Map?) ?? {};
    final lat = (json['latitude'] as num?)?.toDouble() ??
        (loc['latitude'] as num?)?.toDouble() ??
        0;
    final lng = (json['longitude'] as num?)?.toDouble() ??
        (loc['longitude'] as num?)?.toDouble() ??
        0;

    return ConvoyRider(
      userId: parsedUserId,
      name: parsedName.isEmpty ? 'Rider' : parsedName,
      role: (json['role'] ?? 'member').toString(),
      vehicleLabel: (json['vehicleLabel'] ?? '').toString(),
      speed: (json['speed'] as num?)?.toDouble() ?? 0,
      latitude: lat,
      longitude: lng,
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
  final double destinationLat;
  final double destinationLng;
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
    this.destinationLat = 0,
    this.destinationLng = 0,
    required this.status,
    this.riders = const [],
  });

  bool get hasDestinationCoordinates =>
      destinationLat != 0 && destinationLng != 0;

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
      destinationLat: (dest['latitude'] as num?)?.toDouble() ?? 0,
      destinationLng: (dest['longitude'] as num?)?.toDouble() ?? 0,
      status: (json['status'] ?? 'waiting').toString(),
      riders: ridersRaw
          .whereType<Map<String, dynamic>>()
          .map(ConvoyRider.fromJson)
          .toList(),
    );
  }
}

/// Abstract repository contract for Convoy, Routing, and Hybrid Tracking operations.
abstract class IConvoyRepository {
  Future<List<ConvoyRide>> fetchAvailableRides();
  Future<ConvoyRide> createRide({
    required String title,
    required String destinationName,
    double destinationLat = 0,
    double destinationLng = 0,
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
  Future<List<PlaceSuggestion>> searchPlaces(String query);
  Future<RoadRoutePlan> fetchRoadRoute({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
  });
  Future<void> sendLocationHttp({
    required String rideCode,
    required double latitude,
    required double longitude,
    required double speedKmh,
  });
  Future<List<ConvoyRider>> fetchLiveRidersHttp(String rideCode);
}

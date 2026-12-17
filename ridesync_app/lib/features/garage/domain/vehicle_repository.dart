/// Domain entity representing a registered vehicle in the user's garage.
class Vehicle {
  final String id;
  final String type; // 'bike' | 'car' | 'cycle'
  final String make;
  final String model;
  final int? year;
  final String registrationNumber;
  final int? engineCc;
  final String fuelType; // 'petrol' | 'diesel' | 'electric' | 'manual_pedal'
  final String insuranceProvider;
  final String insurancePolicyNumber;
  final DateTime? insuranceExpiryDate;
  final DateTime? pucExpiryDate;
  final bool isPrimary;

  const Vehicle({
    required this.id,
    required this.type,
    required this.make,
    required this.model,
    this.year,
    this.registrationNumber = '',
    this.engineCc,
    this.fuelType = 'petrol',
    this.insuranceProvider = '',
    this.insurancePolicyNumber = '',
    this.insuranceExpiryDate,
    this.pucExpiryDate,
    this.isPrimary = false,
  });

  /// Returns true if insurance expires within 30 days or is already expired.
  bool get hasInsuranceAlert {
    if (insuranceExpiryDate == null) return false;
    return insuranceExpiryDate!.difference(DateTime.now()).inDays <= 30;
  }

  /// Returns true if PUC expires within 15 days or is already expired.
  bool get hasPucAlert {
    if (pucExpiryDate == null) return false;
    return pucExpiryDate!.difference(DateTime.now()).inDays <= 15;
  }

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    final ins = (json['insurance'] as Map?) ?? {};
    return Vehicle(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      type: (json['type'] ?? 'bike').toString(),
      make: (json['make'] ?? '').toString(),
      model: (json['model'] ?? '').toString(),
      year: (json['year'] as num?)?.toInt(),
      registrationNumber: (json['registrationNumber'] ?? '').toString(),
      engineCc: (json['engineCc'] as num?)?.toInt(),
      fuelType: (json['fuelType'] ?? 'petrol').toString(),
      insuranceProvider: (ins['provider'] ?? '').toString(),
      insurancePolicyNumber: (ins['policyNumber'] ?? '').toString(),
      insuranceExpiryDate: _parseDate(ins['expiryDate']),
      pucExpiryDate: _parseDate(json['pucExpiryDate']),
      isPrimary: json['isPrimary'] == true,
    );
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw == null || raw.toString().isEmpty) return null;
    return DateTime.tryParse(raw.toString());
  }

  Map<String, dynamic> toPayload() {
    return {
      'type': type,
      'make': make.trim(),
      'model': model.trim(),
      if (year != null) 'year': year,
      'registrationNumber': registrationNumber.trim().toUpperCase(),
      if (engineCc != null) 'engineCc': engineCc,
      'fuelType': fuelType,
      'insurance': {
        'provider': insuranceProvider.trim(),
        'policyNumber': insurancePolicyNumber.trim(),
        if (insuranceExpiryDate != null)
          'expiryDate': insuranceExpiryDate!.toIso8601String(),
      },
      if (pucExpiryDate != null) 'pucExpiryDate': pucExpiryDate!.toIso8601String(),
      'isPrimary': isPrimary,
    };
  }
}

/// Quick-pick catalog item returned by `/api/vehicles/specs-catalog`.
class VehicleSpec {
  final String type;
  final String make;
  final String model;
  final int engineCc;
  final String category;

  const VehicleSpec({
    required this.type,
    required this.make,
    required this.model,
    required this.engineCc,
    required this.category,
  });

  factory VehicleSpec.fromJson(Map<String, dynamic> json) {
    return VehicleSpec(
      type: (json['type'] ?? 'bike').toString(),
      make: (json['make'] ?? '').toString(),
      model: (json['model'] ?? '').toString(),
      engineCc: (json['engineCc'] as num?)?.toInt() ?? 0,
      category: (json['category'] ?? '').toString(),
    );
  }
}

/// Abstract repository contract for Garage & Vehicle Management.
abstract class IVehicleRepository {
  Future<List<Vehicle>> fetchVehicles();
  Future<Vehicle> addVehicle(Vehicle vehicle);
  Future<Vehicle> updateVehicle(String id, Vehicle vehicle);
  Future<void> deleteVehicle(String id);
  Future<List<VehicleSpec>> fetchSpecsCatalog(String type);
}

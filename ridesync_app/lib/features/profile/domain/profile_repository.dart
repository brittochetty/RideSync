/// Domain entity representing a user's profile, emergency card, and riding portfolio.
class RiderProfileData {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String gender;
  final String bloodGroup;
  final String emergencyName;
  final String emergencyPhone;
  final String emergencyRelation;
  final String bio;
  final String experienceLevel;
  final int totalRidesCount;
  final double totalDistanceKm;
  final double longestRideKm;

  const RiderProfileData({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    this.address = '',
    this.gender = 'Prefer not to say',
    this.bloodGroup = 'Unknown',
    this.emergencyName = '',
    this.emergencyPhone = '',
    this.emergencyRelation = '',
    this.bio = '',
    this.experienceLevel = 'intermediate',
    this.totalRidesCount = 0,
    this.totalDistanceKm = 0,
    this.longestRideKm = 0,
  });

  /// Returns true when ICE emergency contact & blood group are incomplete.
  bool get isIceIncomplete =>
      bloodGroup == 'Unknown' ||
      emergencyName.trim().isEmpty ||
      emergencyPhone.trim().isEmpty;

  factory RiderProfileData.fromJson(Map<String, dynamic> json) {
    final ec = (json['emergencyContact'] as Map?) ?? {};
    final rp = (json['riderProfile'] as Map?) ?? {};
    return RiderProfileData(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      gender: (json['gender'] ?? 'Prefer not to say').toString(),
      bloodGroup: (json['bloodGroup'] ?? 'Unknown').toString(),
      emergencyName: (ec['name'] ?? '').toString(),
      emergencyPhone: (ec['phone'] ?? '').toString(),
      emergencyRelation: (ec['relation'] ?? '').toString(),
      bio: (rp['bio'] ?? '').toString(),
      experienceLevel: (rp['experienceLevel'] ?? 'intermediate').toString(),
      totalRidesCount: (rp['totalRidesCount'] as num?)?.toInt() ?? 0,
      totalDistanceKm: (rp['totalDistanceKm'] as num?)?.toDouble() ?? 0,
      longestRideKm: (rp['longestRideKm'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toUpdatePayload() {
    return {
      'name': name.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'gender': gender,
      'bloodGroup': bloodGroup,
      'emergencyContact': {
        'name': emergencyName.trim(),
        'phone': emergencyPhone.trim(),
        'relation': emergencyRelation.trim(),
      },
      'bio': bio.trim(),
      'experienceLevel': experienceLevel,
    };
  }
}

/// Abstract repository contract for fetching and updating user profile & portfolio.
abstract class IProfileRepository {
  /// Fetches latest user profile and ride stats from the backend.
  Future<RiderProfileData> fetchProfile();

  /// Persists updated user profile, address, gender, ICE card, and portfolio.
  Future<RiderProfileData> updateProfile(RiderProfileData profile);
}

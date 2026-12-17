import 'package:flutter_test/flutter_test.dart';
import 'package:ridesync_app/core/error/failures.dart';
import 'package:ridesync_app/features/profile/domain/profile_repository.dart';
import 'package:ridesync_app/features/profile/presentation/profile_controller.dart';

/// Mock implementation of [IProfileRepository] for unit testing.
class MockProfileRepository implements IProfileRepository {
  bool shouldFail = false;

  RiderProfileData _stored = const RiderProfileData(
    id: 'user_1',
    name: 'Britto',
    email: 'britto@ridesync.com',
    phone: '9876543210',
    address: 'Malad West, Mumbai',
    gender: 'Male',
    bloodGroup: 'O+',
    emergencyName: 'Dad',
    emergencyPhone: '9876500000',
    emergencyRelation: 'Father',
    totalRidesCount: 5,
    totalDistanceKm: 240,
    longestRideKm: 110,
  );

  @override
  Future<RiderProfileData> fetchProfile() async {
    if (shouldFail) {
      throw const ServerFailure('Failed to load profile');
    }
    return _stored;
  }

  @override
  Future<RiderProfileData> updateProfile(RiderProfileData profile) async {
    if (shouldFail) {
      throw const ServerFailure('Failed to update profile');
    }
    _stored = profile;
    return _stored;
  }
}

void main() {
  late MockProfileRepository mockRepo;
  late ProfileController controller;

  setUp(() {
    mockRepo = MockProfileRepository();
    controller = ProfileController(mockRepo);
  });

  group('ProfileController Unit Tests', () {
    test('loadProfile populates profile data including address & gender', () async {
      await controller.loadProfile();

      expect(controller.state.profile?.name, 'Britto');
      expect(controller.state.profile?.address, 'Malad West, Mumbai');
      expect(controller.state.profile?.gender, 'Male');
      expect(controller.state.profile?.isIceIncomplete, false);
      expect(controller.state.errorMessage, null);
    });

    test('saveProfile updates profile and clears errors', () async {
      await controller.loadProfile();
      const updated = RiderProfileData(
        id: 'user_1',
        name: 'Britto Chetty',
        email: 'britto@ridesync.com',
        address: 'Andheri West, Mumbai',
        gender: 'Male',
        bloodGroup: 'A+',
        emergencyName: 'Mom',
        emergencyPhone: '9999988888',
        emergencyRelation: 'Mother',
      );

      final ok = await controller.saveProfile(updated);

      expect(ok, true);
      expect(controller.state.profile?.name, 'Britto Chetty');
      expect(controller.state.profile?.address, 'Andheri West, Mumbai');
      expect(controller.state.profile?.bloodGroup, 'A+');
    });

    test('loadProfile failure captures error message safely', () async {
      mockRepo.shouldFail = true;
      await controller.loadProfile();

      expect(controller.state.profile, null);
      expect(controller.state.errorMessage, 'Failed to load profile');
    });
  });
}

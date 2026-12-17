import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/app_storage.dart';
import '../domain/profile_repository.dart';

/// Concrete implementation of [IProfileRepository] using [ApiClient] and [IStorageService].
class ProfileRepositoryImpl implements IProfileRepository {
  final ApiClient _apiClient;
  final IStorageService _storageService;

  ProfileRepositoryImpl(this._apiClient, this._storageService);

  @override
  Future<RiderProfileData> fetchProfile() async {
    try {
      final res = await _apiClient.dio.get('/auth/profile');
      final userJson = res.data['user'] as Map<String, dynamic>;
      await _storageService.saveUser(userJson);
      return RiderProfileData.fromJson(userJson);
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<RiderProfileData> updateProfile(RiderProfileData profile) async {
    try {
      final res = await _apiClient.dio.put(
        '/auth/profile',
        data: profile.toUpdatePayload(),
      );
      final userJson = res.data['user'] as Map<String, dynamic>;
      await _storageService.saveUser(userJson);
      return RiderProfileData.fromJson(userJson);
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }
}

/// Dependency Injection provider for [IProfileRepository].
final profileRepositoryProvider = Provider<IProfileRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  final storage = ref.watch(storageServiceProvider);
  return ProfileRepositoryImpl(client, storage);
});

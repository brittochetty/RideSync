import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/app_storage.dart';
import '../domain/auth_repository.dart';

/// Concrete implementation of [IAuthRepository] using Dio and Secure Storage.
class AuthRepositoryImpl implements IAuthRepository {
  final ApiClient _apiClient;
  final IStorageService _storageService;

  AuthRepositoryImpl(this._apiClient, this._storageService);

  @override
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/login',
        data: {'email': email.trim(), 'password': password},
      );
      return response.data as Map<String, dynamic>;
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    try {
      final payload = {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
      };
      if (phone != null && phone.trim().isNotEmpty) {
        payload['phone'] = phone.trim();
      }

      final response = await _apiClient.dio.post('/auth/register', data: payload);
      return response.data as Map<String, dynamic>;
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<String> forgotPassword(String email) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/forgot-password',
        data: {'email': email.trim()},
      );
      return response.data['message']?.toString() ?? 'Password reset link sent to your email.';
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<String> resetPassword({required String token, required String newPassword}) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/reset-password/$token',
        data: {'password': newPassword},
      );
      return response.data['message']?.toString() ?? 'Password reset successful!';
    } catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  @override
  Future<void> saveSession({required String token, required Map<String, dynamic> user}) async {
    await _storageService.saveToken(token);
    await _storageService.saveUser(user);
  }

  @override
  Future<String?> getStoredToken() => _storageService.getToken();

  @override
  Future<Map<String, dynamic>?> getStoredUser() => _storageService.getUser();

  @override
  Future<bool> hasMpin() => _storageService.hasMpin();

  @override
  Future<void> saveMpin(String pin) => _storageService.saveMpin(pin);

  @override
  Future<bool> verifyMpin(String enteredPin) async {
    final stored = await _storageService.getMpin();
    return stored == enteredPin;
  }

  @override
  Future<void> logout() => _storageService.clearAll();
}

/// Dependency Injection provider for AuthRepository.
final authRepositoryProvider = Provider<IAuthRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  final storage = ref.watch(storageServiceProvider);
  return AuthRepositoryImpl(client, storage);
});

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Contract interface for secure storage operations.
/// Follows Interface Segregation and Dependency Inversion principles.
abstract class IStorageService {
  Future<void> saveToken(String token);
  Future<String?> getToken();
  Future<void> saveUser(Map<String, dynamic> user);
  Future<Map<String, dynamic>?> getUser();
  Future<void> saveMpin(String mpin);
  Future<String?> getMpin();
  Future<bool> hasMpin();
  Future<void> clearAll();
}

/// Secure storage implementation backed by hardware Keystore / Keychain.
class AppStorage implements IStorageService {
  final FlutterSecureStorage _storage;

  AppStorage([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const String _keyToken = 'ridesync_jwt_token';
  static const String _keyUser = 'ridesync_user_profile';
  static const String _keyMpin = 'ridesync_user_mpin';

  @override
  Future<void> saveToken(String token) async {
    await _storage.write(key: _keyToken, value: token);
  }

  @override
  Future<String?> getToken() async {
    return await _storage.read(key: _keyToken);
  }

  @override
  Future<void> saveUser(Map<String, dynamic> user) async {
    await _storage.write(key: _keyUser, value: jsonEncode(user));
  }

  @override
  Future<Map<String, dynamic>?> getUser() async {
    final raw = await _storage.read(key: _keyUser);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveMpin(String mpin) async {
    await _storage.write(key: _keyMpin, value: mpin);
  }

  @override
  Future<String?> getMpin() async {
    return await _storage.read(key: _keyMpin);
  }

  @override
  Future<bool> hasMpin() async {
    final pin = await getMpin();
    return pin != null && pin.isNotEmpty;
  }

  @override
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}

/// Riverpod provider for secure storage. Injected cleanly wherever needed.
final storageServiceProvider = Provider<IStorageService>((ref) {
  return AppStorage();
});

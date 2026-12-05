import 'package:flutter_test/flutter_test.dart';
import 'package:ridesync_app/features/auth/domain/auth_repository.dart';
import 'package:ridesync_app/features/auth/presentation/auth_controller.dart';
import 'package:ridesync_app/core/error/failures.dart';

/// Mock implementation of [IAuthRepository] for unit testing.
/// Demonstrates complete decoupling from HTTP/Database (Principle #4 & #5).
class MockAuthRepository implements IAuthRepository {
  bool shouldFail = false;

  @override
  Future<Map<String, dynamic>> login(String email, String password) async {
    if (shouldFail) {
      throw const AuthFailure('Invalid credentials', 401);
    }
    return {
      'token': 'mock_jwt_token_123',
      'user': {'name': 'Test Rider', 'email': email},
    };
  }

  @override
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    return {
      'token': 'mock_jwt_token_123',
      'user': {'name': name, 'email': email},
    };
  }

  @override
  Future<String> forgotPassword(String email) async {
    if (shouldFail) {
      throw const ServerFailure('User not found');
    }
    return 'Recovery email sent!';
  }

  @override
  Future<String> resetPassword({required String token, required String newPassword}) async {
    if (shouldFail) {
      throw const AuthFailure('Invalid token', 400);
    }
    return 'Password reset successfully!';
  }

  @override
  Future<void> saveSession({required String token, required Map<String, dynamic> user}) async {}

  @override
  Future<String?> getStoredToken() async => null;

  @override
  Future<Map<String, dynamic>?> getStoredUser() async => null;

  @override
  Future<bool> hasMpin() async => false;

  @override
  Future<void> saveMpin(String pin) async {}

  @override
  Future<bool> verifyMpin(String enteredPin) async => enteredPin == '1234';

  @override
  Future<void> logout() async {}
}

void main() {
  late MockAuthRepository mockRepo;
  late AuthController controller;

  setUp(() {
    mockRepo = MockAuthRepository();
    controller = AuthController(mockRepo);
  });

  group('AuthController Unit Tests (Principle #4: Testability)', () {
    test('Initial state is unauthenticated', () {
      expect(controller.state.isAuthenticated, false);
      expect(controller.state.token, null);
    });

    test('Login success updates state with token and user', () async {
      final success = await controller.login('rider@ridesync.com', 'secret123');

      expect(success, true);
      expect(controller.state.isAuthenticated, true);
      expect(controller.state.token, 'mock_jwt_token_123');
      expect(controller.state.user?['name'], 'Test Rider');
      expect(controller.state.errorMessage, null);
    });

    test('Login failure sets error message and keeps unauthenticated', () async {
      mockRepo.shouldFail = true;

      final success = await controller.login('wrong@ridesync.com', 'badpass');

      expect(success, false);
      expect(controller.state.isAuthenticated, false);
      expect(controller.state.errorMessage, 'Invalid credentials');
    });

    test('Forgot password sends recovery link successfully', () async {
      final message = await controller.forgotPassword('rider@ridesync.com');

      expect(message, 'Recovery email sent!');
      expect(controller.state.errorMessage, null);
    });

    test('Forgot password failure captures error message', () async {
      mockRepo.shouldFail = true;

      final message = await controller.forgotPassword('unknown@ridesync.com');

      expect(message, null);
      expect(controller.state.errorMessage, 'User not found');
    });

    test('Logout clears state completely', () async {
      await controller.login('rider@ridesync.com', 'secret123');
      expect(controller.state.isAuthenticated, true);

      await controller.logout();
      expect(controller.state.isAuthenticated, false);
      expect(controller.state.token, null);
    });
  });
}

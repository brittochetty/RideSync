import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_state.dart';
import '../domain/auth_repository.dart';
import '../data/auth_repository_impl.dart';

/// StateNotifier orchestrating Authentication workflow.
/// Completely decoupled from HTTP frameworks and storage drivers.
class AuthController extends StateNotifier<AuthState> {
  final IAuthRepository _authRepository;

  AuthController(this._authRepository) : super(const AuthState()) {
    checkInitialSession();
  }

  /// Automatically restores rider session on app cold-start.
  Future<void> checkInitialSession() async {
    state = state.copyWith(isLoading: true);
    try {
      final token = await _authRepository.getStoredToken();
      final user = await _authRepository.getStoredUser();
      final hasMpin = await _authRepository.hasMpin();

      if (token != null && token.isNotEmpty) {
        state = state.copyWith(
          isAuthenticated: true,
          token: token,
          user: user,
          hasMpin: hasMpin,
          // Require MPIN unlock on app restart if MPIN is configured
          isUnlocked: !hasMpin,
          isLoading: false,
        );
      } else {
        state = state.copyWith(isAuthenticated: false, isUnlocked: false, isLoading: false);
      }
    } catch (_) {
      state = state.copyWith(isAuthenticated: false, isLoading: false);
    }
  }

  /// Authenticates user credentials against the backend.
  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await _authRepository.login(email, password);
      final token = data['token'] as String;
      final user = data['user'] as Map<String, dynamic>;

      await _authRepository.saveSession(token: token, user: user);
      final hasMpin = await _authRepository.hasMpin();

      state = state.copyWith(
        isAuthenticated: true,
        token: token,
        user: user,
        hasMpin: hasMpin,
        isUnlocked: true,
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Registers a new rider profile.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await _authRepository.register(
        name: name,
        email: email,
        password: password,
        phone: phone,
      );
      final token = data['token'] as String;
      final user = data['user'] as Map<String, dynamic>;

      await _authRepository.saveSession(token: token, user: user);
      final hasMpin = await _authRepository.hasMpin();

      state = state.copyWith(
        isAuthenticated: true,
        token: token,
        user: user,
        hasMpin: hasMpin,
        isUnlocked: true,
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Sends password recovery link to the given email.
  Future<String?> forgotPassword(String email) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final message = await _authRepository.forgotPassword(email);
      state = state.copyWith(isLoading: false);
      return message;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  /// Resets password with security token.
  Future<String?> resetPassword(String token, String newPassword) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final message = await _authRepository.resetPassword(token: token, newPassword: newPassword);
      state = state.copyWith(isLoading: false);
      return message;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  /// Saves the 4-digit quick cockpit unlock MPIN.
  Future<void> saveMpin(String pin) async {
    await _authRepository.saveMpin(pin);
    state = state.copyWith(hasMpin: true, isUnlocked: true);
  }

  /// Verifies entered MPIN.
  Future<bool> verifyMpin(String enteredPin) async {
    final valid = await _authRepository.verifyMpin(enteredPin);
    if (valid) {
      state = state.copyWith(isUnlocked: true);
    }
    return valid;
  }

  /// Locks the cockpit so the rider must enter MPIN to resume.
  void lockCockpit() {
    if (state.hasMpin) {
      state = state.copyWith(isUnlocked: false);
    }
  }

  /// Marks cockpit as unlocked.
  void unlockCockpit() {
    state = state.copyWith(isUnlocked: true);
  }

  /// Wipes all credentials and securely logs out rider.
  Future<void> logout() async {
    await _authRepository.logout();
    state = const AuthState();
  }
}

/// Riverpod provider for AuthController, injecting the repository cleanly.
final authProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return AuthController(repo);
});

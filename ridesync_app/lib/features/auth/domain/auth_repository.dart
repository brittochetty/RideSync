/// Abstract repository contract for authentication operations.
/// Shields UI controllers from network and serialization details.
abstract class IAuthRepository {
  /// Authenticates user credentials.
  Future<Map<String, dynamic>> login(String email, String password);

  /// Registers a new rider account.
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  });

  /// Initiates password recovery email.
  Future<String> forgotPassword(String email);

  /// Resets password using the received recovery token.
  Future<String> resetPassword({required String token, required String newPassword});

  /// Persists authentication session locally.
  Future<void> saveSession({required String token, required Map<String, dynamic> user});

  /// Reads stored JWT token if present.
  Future<String?> getStoredToken();

  /// Reads stored rider profile if present.
  Future<Map<String, dynamic>?> getStoredUser();

  /// Checks if quick cockpit MPIN is established.
  Future<bool> hasMpin();

  /// Saves the 4-digit quick unlock MPIN.
  Future<void> saveMpin(String pin);

  /// Validates entered MPIN against secure hardware storage.
  Future<bool> verifyMpin(String enteredPin);

  /// Wipes all credentials and logs out.
  Future<void> logout();
}

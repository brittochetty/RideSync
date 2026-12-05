/// Immutable authentication state for Riverpod [AuthController].
class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final Map<String, dynamic>? user;
  final String? token;
  final bool hasMpin;
  final bool isUnlocked;
  final String? errorMessage;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.user,
    this.token,
    this.hasMpin = false,
    this.isUnlocked = false,
    this.errorMessage,
  });

  /// Creates a modified copy of [AuthState].
  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    Map<String, dynamic>? user,
    String? token,
    bool? hasMpin,
    bool? isUnlocked,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      token: token ?? this.token,
      hasMpin: hasMpin ?? this.hasMpin,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

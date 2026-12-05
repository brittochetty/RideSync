/// Domain failure abstraction representing expected operational errors.
abstract class Failure {
  final String message;
  final int? statusCode;

  const Failure(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

/// Thrown when there is no network connection or a timeout occurs.
class NetworkFailure extends Failure {
  const NetworkFailure([String message = 'Network connection failed. Please check your internet.'])
      : super(message);
}

/// Thrown when credentials fail or session is unauthorized (401/403).
class AuthFailure extends Failure {
  const AuthFailure(String message, [int? statusCode]) : super(message, statusCode);
}

/// Thrown when the backend server fails (500).
class ServerFailure extends Failure {
  const ServerFailure([String message = 'Server error occurred. Please try again later.'])
      : super(message, 500);
}

/// Thrown when input data is invalid (e.g. malformed email or weak password).
class ValidationFailure extends Failure {
  const ValidationFailure(String message) : super(message);
}

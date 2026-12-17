/// Utility class for input validation and security sanitization.
class Validators {
  // Regex for standard RFC 5322 compliant email format
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9.!#$%&’*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)*$',
  );

  /// Validates email address format. Returns null if valid, error message otherwise.
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email address is required';
    }
    final trimmed = value.trim();
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  /// Validates password strength (minimum 6 characters for safety).
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  /// Validates user full name.
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Full name is required';
    }
    if (value.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  /// Validates 4-digit cockpit MPIN.
  static String? validateMpin(String? value) {
    if (value == null || value.isEmpty) {
      return 'MPIN is required';
    }
    if (value.length != 4 || !RegExp(r'^[0-9]{4}$').hasMatch(value)) {
      return 'MPIN must be exactly 4 numeric digits';
    }
    return null;
  }

  /// Validates an optional phone number (empty allowed; if provided, must be 7-15 digits).
  static String? validateOptionalPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final cleaned = value.replaceAll(RegExp(r'[\s\-\+\(\)]'), '');
    if (!RegExp(r'^[0-9]{7,15}$').hasMatch(cleaned)) {
      return 'Enter a valid phone number (7–15 digits)';
    }
    return null;
  }

  /// Validates a required text field with a minimum length.
  static String? validateRequiredText(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel is required';
    }
    return null;
  }

  /// Validates vehicle registration number (required for motor vehicles, optional for cycles).
  static String? validateRegistration(String? value, {required bool isCycle}) {
    if (isCycle) return null;
    if (value == null || value.trim().isEmpty) {
      return 'Registration number is required';
    }
    final normalized = value.trim().toUpperCase().replaceAll(' ', '');
    if (!RegExp(r'^[A-Z0-9\-]{4,15}$').hasMatch(normalized)) {
      return 'Enter a valid registration plate (e.g. MH02AB1234)';
    }
    return null;
  }
}

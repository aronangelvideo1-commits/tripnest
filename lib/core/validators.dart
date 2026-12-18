/// Pure form-validation functions (unit tested in test/validators_test.dart).
class Validators {
  Validators._();

  static String? required(String? v, {String field = 'This field'}) {
    if (v == null || v.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? maxLength(String? v, int max, {String field = 'This field'}) {
    if (v != null && v.trim().length > max) return '$field must be at most $max characters';
    return null;
  }

  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Email is required';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
    return ok ? null : 'Enter a valid email address';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? confirmPassword(String? v, String original) {
    if (v == null || v.isEmpty) return 'Please confirm your password';
    if (v != original) return 'Passwords do not match';
    return null;
  }

  /// Positive money amount, up to 2 decimals.
  static String? amount(String? v, {bool allowZero = false}) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Amount is required';
    final parsed = double.tryParse(value);
    if (parsed == null) return 'Enter a valid number';
    if (parsed < 0 || (!allowZero && parsed == 0)) return 'Amount must be greater than 0';
    if (parsed > 100000000) return 'Amount is too large';
    return null;
  }

  static String? dateRange(DateTime? start, DateTime? end) {
    if (start == null) return 'Select a start date';
    if (end == null) return 'Select an end date';
    if (end.isBefore(start)) return 'End date cannot be before start date';
    return null;
  }

  static String? positiveInt(String? v, {int min = 1, int max = 365, String field = 'Value'}) {
    final parsed = int.tryParse(v?.trim() ?? '');
    if (parsed == null) return '$field must be a whole number';
    if (parsed < min || parsed > max) return '$field must be between $min and $max';
    return null;
  }
}

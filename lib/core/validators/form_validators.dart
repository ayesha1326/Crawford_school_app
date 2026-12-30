/// Input form validators enforcing strict field validation rules
class FormValidators {
  FormValidators._();

  static String? requiredField(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? textLength(
    String? value, {
    required String fieldName,
    int minLength = 2,
    int maxLength = 80,
    bool required = true,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? '$fieldName is required' : null;
    }
    if (trimmed.length < minLength) {
      return '$fieldName must be at least $minLength characters';
    }
    if (trimmed.length > maxLength) {
      return '$fieldName must not exceed $maxLength characters';
    }
    return null;
  }

  static String? validateEmail(String? value, {bool required = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'Email address is required' : null;
    }
    final emailRegex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,6}$');
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    if (value.length > 64) {
      return 'Password must not exceed 64 characters';
    }
    return null;
  }

  static String? validatePhone(String? value, {bool required = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'Phone number is required' : null;
    }
    final digitsOnly = trimmed.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
    if (!RegExp(r'^\d{10,15}$').hasMatch(digitsOnly)) {
      return 'Enter a valid 10–15 digit phone number';
    }
    return null;
  }

  static String? validateNumericRange(
    String? value, {
    required String fieldName,
    double min = 0,
    double? max,
    bool allowDecimal = true,
    bool required = true,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? '$fieldName is required' : null;
    }
    final num? parsed = allowDecimal ? double.tryParse(trimmed) : int.tryParse(trimmed);
    if (parsed == null) {
      return allowDecimal
          ? '$fieldName must be a valid number'
          : '$fieldName must be a whole number';
    }
    if (parsed < min) {
      return '$fieldName must be at least ${min == min.toInt() ? min.toInt() : min}';
    }
    if (max != null && parsed > max) {
      return '$fieldName must not exceed ${max == max.toInt() ? max.toInt() : max}';
    }
    return null;
  }

  static String? validateObtainedMarks(String? value, double totalMarks) {
    final baseErr = validateNumericRange(
      value,
      fieldName: 'Obtained marks',
      min: 0,
      max: totalMarks,
    );
    if (baseErr != null) return baseErr;
    return null;
  }

  static String? validateCnic(String? value, {bool required = false}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'CNIC is required' : null;
    }
    final digits = trimmed.replaceAll('-', '');
    if (!RegExp(r'^\d{13}$').hasMatch(digits)) {
      return 'CNIC must be 13 digits (e.g. 42101-1234567-1)';
    }
    return null;
  }

  static String? validateSchoolUsername(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'School username is required (e.g. CGS-5-12)';
    }
    if (trimmed.contains('@')) {
      return 'Enter your school username (e.g. CGS-5-12), not an email address';
    }
    final normalized = trimmed.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (!RegExp(r'^[A-Z0-9][A-Z0-9\-_]{3,31}$').hasMatch(normalized)) {
      return 'Enter a valid school username (e.g. CGS-5-12)';
    }
    return null;
  }
}

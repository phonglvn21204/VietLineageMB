import '../constants/app_strings.dart';

abstract final class ValidationUtils {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _strongPasswordPattern =
      RegExp(r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d).{8,100}$');

  static String? email(String? value) =>
      value == null || !_emailPattern.hasMatch(value.trim())
          ? AppStrings.invalidEmail
          : null;

  static String? password(String? value) =>
      value == null || value.isEmpty ? AppStrings.requiredPassword : null;

  static String? strongPassword(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.requiredPassword;
    }
    if (!_strongPasswordPattern.hasMatch(value)) {
      return AppStrings.weakPassword;
    }
    return null;
  }

  static String? confirmPassword(String? value, String expected) {
    if (value == null || value.isEmpty) {
      return AppStrings.requiredPassword;
    }
    if (value != expected) {
      return AppStrings.passwordMismatch;
    }
    return null;
  }

  static String? fullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length < 2 || trimmed.length > 100) {
      return AppStrings.requiredFullName;
    }
    return null;
  }
}

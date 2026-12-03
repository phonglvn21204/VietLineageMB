import '../constants/app_strings.dart';

abstract final class ValidationUtils {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? email(String? value) =>
      value == null || !_emailPattern.hasMatch(value.trim())
          ? AppStrings.invalidEmail
          : null;

  static String? password(String? value) =>
      value == null || value.isEmpty ? AppStrings.requiredPassword : null;
}

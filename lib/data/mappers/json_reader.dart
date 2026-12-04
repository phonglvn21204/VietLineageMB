import '../../domain/failure.dart';
import '../../domain/models/page_data.dart';
import '../../shared_ui/constants/app_strings.dart';

Map<String, dynamic> jsonObject(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  return value;
}

T requiredField<T>(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! T) throw const AppFailure(AppStrings.invalidResponse);
  return value;
}

String? optionalText(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) throw const AppFailure(AppStrings.invalidResponse);
  return value;
}

int positiveId(Map<String, dynamic> json, String key) {
  final value = requiredField<int>(json, key);
  if (value < 1) throw const AppFailure(AppStrings.invalidResponse);
  return value;
}

PageData<T> decodePage<T>(
  Object? data,
  T Function(Map<String, dynamic>) decode,
) {
  final json = jsonObject(data);
  final content = requiredField<List<dynamic>>(json, 'content');
  return PageData(
    List<T>.unmodifiable(content.map((item) => decode(jsonObject(item)))),
    last: requiredField<bool>(json, 'last'),
  );
}

Map<String, dynamic> pageQuery(int page) => {'page': page, 'size': 20};

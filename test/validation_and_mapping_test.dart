import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/data/mappers/clan_mapper.dart';
import 'package:vietlineage_mobile/data/mappers/json_reader.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import 'package:vietlineage_mobile/shared_ui/utils/validation_utils.dart';

void main() {
  test('form validation rejects malformed email and empty password', () {
    expect(ValidationUtils.email('a@'), AppStrings.invalidEmail);
    expect(ValidationUtils.email('person@example.com'), isNull);
    expect(ValidationUtils.password(''), AppStrings.requiredPassword);
    expect(ValidationUtils.password('abc'), isNull);
  });

  test('clan mapping accepts nullable fields and rejects malformed ID', () {
    expect(decodeClan({'id': 1, 'name': 'Clan'}).description, isNull);
    expect(() => decodeClan({'id': '1', 'name': 'Clan'}), throwsA(isA<AppFailure>()));
  });

  test('page parser accepts empty page and rejects invalid content', () {
    final page = decodePage({'content': [], 'last': true}, decodeClan);
    expect(page.items, isEmpty);
    expect(page.last, isTrue);
    expect(() => decodePage({'content': null, 'last': true}, decodeClan),
      throwsA(isA<AppFailure>()));
  });
}

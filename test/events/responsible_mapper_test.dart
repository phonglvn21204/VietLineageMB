import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/data/mappers/event_feature_mapper.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

void main() {
  test('responsible list tolerates null or blank fullName', () {
    for (final name in [null, '', '  ']) {
      final option = decodeResponsible({'userId': 12, 'fullName': name});
      expect(option.id, 12);
      expect(option.name, AppStrings.optionId(12));
    }
    expect(decodeResponsible({'userId': 12, 'fullName': ' Anh '}).name, 'Anh');
  });
}

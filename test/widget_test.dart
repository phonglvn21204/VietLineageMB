import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models.dart';

void main() {
  test('token pair round trips', () {
    const pair = TokenPair('access', 'refresh');
    final parsed = TokenPair.fromJson(pair.toJson());
    expect(parsed.accessToken, 'access');
    expect(parsed.refreshToken, 'refresh');
  });

  test('empty token is rejected', () {
    expect(() => TokenPair.fromJson({'accessToken': '', 'refreshToken': 'r'}),
      throwsFormatException);
  });
}

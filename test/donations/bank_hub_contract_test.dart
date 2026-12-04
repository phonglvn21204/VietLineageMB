import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/data/mappers/bank_hub_mapper.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/bank_hub.dart';

void main() {
  test('hosted URL is scoped to environment and purpose', () {
    final json = <String, dynamic>{
      'connectionVersion': 7,
      'purpose': BankLinkPurpose.link.wire,
      'hostedLinkUrl': 'https://bankhub-sandbox.sepay.vn/link/token',
      'expiresAt': '2026-12-05T10:00:00Z',
    };
    expect(
        decodeBankLink(json, 'SANDBOX', BankLinkPurpose.link).url.host,
        'bankhub-sandbox.sepay.vn');
    expect(() => decodeBankLink(json, 'LIVE', BankLinkPurpose.link),
        throwsA(isA<AppFailure>()));
    expect(() => decodeBankLink(json, 'SANDBOX', BankLinkPurpose.unlink),
        throwsA(isA<AppFailure>()));
    for (final url in [
      'http://bankhub-sandbox.sepay.vn/link',
      'https://bankhub-sandbox.sepay.vn.example.org/link',
      'https://evil@bankhub-sandbox.sepay.vn/link',
      'https://bankhub-sandbox.sepay.vn:444/link',
    ]) {
      expect(
          () => decodeBankLink(
              {...json, 'hostedLinkUrl': url}, 'SANDBOX', BankLinkPurpose.link),
          throwsA(isA<AppFailure>()));
    }
  });
}

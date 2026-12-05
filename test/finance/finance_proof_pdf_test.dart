import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/private_photo.dart';

void main() {
  test('PDF is permitted only by the finance proof picker', () {
    final bytes = Uint8List.fromList('%PDF-1.7'.codeUnits);
    expect(PrivatePhoto.parse(bytes, maxBytes: 5242880), isNull);
    expect(
        PrivatePhoto.parse(bytes, maxBytes: 5242880, allowPdf: true)?.mime,
        'application/pdf');
    expect(PrivatePhoto.parse(bytes, maxBytes: 7, allowPdf: true), isNull);
  });
}

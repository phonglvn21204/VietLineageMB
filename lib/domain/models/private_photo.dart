import 'dart:typed_data';

class PrivatePhoto {
  PrivatePhoto._(this.bytes, this.mime);
  final Uint8List bytes;
  final String mime;

  static PrivatePhoto? parse(Uint8List bytes,
      {required int maxBytes, bool allowPdf = false}) {
    if (bytes.isEmpty || bytes.length > maxBytes) return null;
    bool has(int offset, List<int> marker) =>
        bytes.length >= offset + marker.length &&
        List.generate(marker.length, (i) => i)
            .every((i) => bytes[offset + i] == marker[i]);
    if (allowPdf && bytes.length < 8) return null;
    if (allowPdf && has(0, '%PDF-'.codeUnits)) {
      return PrivatePhoto._(Uint8List.fromList(bytes), 'application/pdf');
    }
    final mime = switch ((
      has(0, [0xff, 0xd8, 0xff]),
      has(0, [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
      has(0, 'RIFF'.codeUnits) && has(8, 'WEBP'.codeUnits),
    )) {
      (true, _, _) => 'image/jpeg',
      (_, true, _) => 'image/png',
      (_, _, true) => 'image/webp',
      _ => null,
    };
    return mime == null
        ? null
        : PrivatePhoto._(Uint8List.fromList(bytes), mime);
  }
}

class SignedPrivateFile {
  const SignedPrivateFile(
      {required this.url,
      required this.method,
      required this.expiresAt,
      required this.headers});
  final Uri url;
  final String method;
  final DateTime expiresAt;
  final Map<String, String> headers;
  bool get fresh => DateTime.now().isBefore(expiresAt);
}

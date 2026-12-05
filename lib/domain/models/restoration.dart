import 'dart:typed_data';

enum RestorationMode { restore, colorize }

const restorationMaxBytes = 10 * 1024 * 1024;
const restorationMaxPixels = 20000000;

String? restorationPhotoMime(Uint8List bytes) => switch (bytes) {
      [0xff, 0xd8, 0xff, ...] => 'image/jpeg',
      [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, ...] => 'image/png',
      _ => null,
    };

enum RestorationFilter {
  pending,
  processing,
  saving,
  done,
  rejected,
  failed,
  cancelled,
  unknown
}

typedef RestorationUsage = ({
  int limit,
  int consumed,
  int reserved,
  int remaining
});

typedef RestorationJob = ({
  int id,
  int version,
  String status,
  String? errorCode,
  bool hasResult,
});

typedef RestorationUpload = ({int id, int version});

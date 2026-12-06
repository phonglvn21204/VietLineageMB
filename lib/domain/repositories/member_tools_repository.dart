import 'dart:typed_data';

import '../models/page_data.dart';
import '../models/restoration.dart';

typedef ClanAlbum = ({
  int id,
  String name,
  String? description,
  int count,
  Uri? cover
});
typedef ClanMedia = ({int id, String? caption, bool isImage, Uri? url});
typedef PublicAlbum = ({int id, String name, String? description});
typedef ReportReceipt = ({int id, String status, String submittedAt});

enum ReportFilter { pending, reviewing, resolved, rejected }

typedef ReportDetail = ({
  ReportReceipt receipt,
  String? description,
  String? note,
  String? outcomeCode,
});

enum WebsiteReportReason {
  inaccurate('CONTENT_INACCURACY'),
  privacy('PRIVACY_CONCERN'),
  inappropriate('INAPPROPRIATE_CONTENT'),
  other('OTHER');

  const WebsiteReportReason(this.code);
  final String code;
}

typedef WebsiteReport = ({
  String requestId,
  WebsiteReportReason reason,
  String description,
  bool concernsOwner,
});

typedef AlbumPhotoInput = ({Uint8List bytes, String caption});
typedef AlbumInput = ({String name, String description});

const albumNameMaxLength = 100;
const albumDescriptionMaxLength = 255;
const albumPhotoMaxBytes = 20 * 1024 * 1024;
const albumCaptionMaxLength = 255;

String? albumPhotoMime(Uint8List bytes) => switch (bytes) {
      [0xff, 0xd8, 0xff, ...] => 'image/jpeg',
      [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, ...] => 'image/png',
      [0x52, 0x49, 0x46, 0x46, _, _, _, _, 0x57, 0x45, 0x42, 0x50, ...] =>
        'image/webp',
      _ => null,
    };

abstract interface class MemberToolsRepository {
  Future<ClanAlbum> createAlbum(int clanId, AlbumInput input);
  Future<void> uploadPhoto(int clanId, int albumId, AlbumPhotoInput photo);
  Future<PageData<ClanAlbum>> albums(int clanId, int page, String keyword);
  Future<PageData<ClanMedia>> albumMedia(int clanId, int albumId, int page);
  Future<PageData<ReportReceipt>> reports(int page, {ReportFilter? filter});
  Future<ReportDetail> report(int id);
  Future<void> checkReportTarget(int clanId);
  Future<ReportReceipt> submit(int clanId, WebsiteReport input);
  Future<bool> canRestore(int clanId);
  Future<RestorationUsage?> restorationUsage(int clanId);
  Future<RestorationUpload> prepareRestoration(int clanId, Uint8List bytes,
      {void Function(int id)? onTicket});
  Future<RestorationUpload> recoverRestorationUpload(int clanId, int id);
  Future<RestorationJob> submitRestoration(
      int clanId, RestorationUpload upload, RestorationMode mode, String key);
  Future<PageData<RestorationJob>> restorationJobs(int clanId, int page,
      {RestorationFilter? filter});
  Future<RestorationJob> restorationJob(int clanId, int id);
  Future<RestorationJob> cancelRestoration(int clanId, RestorationJob job);
  Future<Uint8List> restorationOriginal(int clanId, int id);
  Future<Uint8List> restorationResult(int clanId, int id);
  Future<PageData<PublicAlbum>> publicAlbums(String slug);
  Future<PageData<ClanMedia>> publicAlbum(String slug, int id, int page);
}

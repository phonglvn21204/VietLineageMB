import 'dart:typed_data';

import '../models/page_data.dart';

typedef ClanAlbum = ({
  int id,
  String name,
  String? description,
  int count,
  Uri? cover
});
typedef ClanMedia = ({int id, String? caption, bool isImage, Uri? url});
typedef ReportReceipt = ({int id, String status, String submittedAt});
typedef ReportDetail = ({
  ReportReceipt receipt,
  String? description,
  String? note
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

abstract interface class MemberToolsRepository {
  Future<void> uploadPhoto(int clanId, int albumId, AlbumPhotoInput photo);
  Future<PageData<ClanAlbum>> albums(int clanId, int page, String keyword);
  Future<PageData<ClanMedia>> albumMedia(int clanId, int albumId, int page);
  Future<PageData<ReportReceipt>> reports(int page);
  Future<ReportDetail> report(int id);
  Future<ReportReceipt> submit(int clanId, WebsiteReport input);
  Future<bool> canRestore(int clanId);
}

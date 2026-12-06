import 'dart:math';

import '../../domain/models/page_data.dart';
import '../../domain/repositories/member_tools_repository.dart';
import '../common/paged_controller.dart';
import 'restoration_controller.dart';

class MemberToolsController {
  MemberToolsController(this.clanId, this._repository);

  final int clanId;
  final MemberToolsRepository _repository;

  RestorationController restoration() =>
      RestorationController(clanId, _repository);

  Future<PageData<ClanAlbum>> albums(int page, String keyword) =>
      _repository.albums(clanId, page, keyword);
  Future<ClanAlbum> createAlbum(AlbumInput input) =>
      _repository.createAlbum(clanId, input);
  PagedController<ClanMedia> openAlbum(int id) =>
      PagedController((page) => _repository.albumMedia(clanId, id, page))
        ..start();
  PagedController<ReportReceipt> openReports([ReportFilter? filter]) =>
      PagedController((page) => _repository.reports(page, filter: filter),
          identity: (ReportReceipt receipt) => receipt.id)
        ..start();
  Future<void> uploadPhoto(int albumId, AlbumPhotoInput photo) =>
      _repository.uploadPhoto(clanId, albumId, photo);

  Future<ReportDetail> report(int id) => _repository.report(id);
  Future<bool> canRestore() => _repository.canRestore(clanId);
  Future<void> checkReportTarget() => _repository.checkReportTarget(clanId);
  Future<ReportReceipt> submit(WebsiteReport input) =>
      _repository.submit(clanId, input);

  static String requestId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

class PublicLibraryController {
  PublicLibraryController(this.slug, this._repository);
  final String slug;
  final MemberToolsRepository _repository;

  PagedController<PublicAlbum> open() =>
      PagedController<PublicAlbum>((_) => _repository.publicAlbums(slug))
        ..start();
  PagedController<ClanMedia> album(int id) => PagedController<ClanMedia>(
      (page) => _repository.publicAlbum(slug, id, page))
    ..start();
}

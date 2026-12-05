import 'dart:typed_data';

import '../../domain/models/restoration.dart';
import '../../domain/repositories/member_tools_repository.dart';
import '../common/paged_controller.dart';

class RestorationController {
  RestorationController(this.clanId, this._repository);
  final int clanId;
  final MemberToolsRepository _repository;

  Future<RestorationUsage?> usage() => _repository.restorationUsage(clanId);
  PagedController<RestorationJob> openJobs(RestorationFilter? filter) =>
      PagedController(
          (page) => _repository.restorationJobs(clanId, page, filter: filter))
        ..start();
  Future<RestorationUpload> prepare(
          Uint8List bytes, void Function(int) onTicket) =>
      _repository.prepareRestoration(clanId, bytes, onTicket: onTicket);
  Future<RestorationUpload> recoverUpload(int id) =>
      _repository.recoverRestorationUpload(clanId, id);
  Future<RestorationJob> submit(
          RestorationUpload upload, RestorationMode mode, String key) =>
      _repository.submitRestoration(clanId, upload, mode, key);
  Future<RestorationJob> job(int id) => _repository.restorationJob(clanId, id);
  Future<RestorationJob> cancel(RestorationJob job) =>
      _repository.cancelRestoration(clanId, job);
  Future<Uint8List> original(int id) =>
      _repository.restorationOriginal(clanId, id);
  Future<Uint8List> result(int id) => _repository.restorationResult(clanId, id);
}

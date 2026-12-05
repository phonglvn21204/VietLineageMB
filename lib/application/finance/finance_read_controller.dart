import '../../domain/failure.dart';
import '../../domain/models/finance_read.dart';
import '../../domain/models/page_data.dart';
import '../../domain/models/private_photo.dart';
import '../../domain/repositories/finance_read_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

class FinanceReadController {
  const FinanceReadController(this.repository, this.planId, this.current,
      {required this.ownCash});
  final FinanceReadRepository repository;
  final int planId;
  final bool Function() current;
  final bool ownCash;

  bool get active => current() && repository.sessionActive;
  void _require() {
    if (!active) throw const AppFailure(AppStrings.sessionExpired);
  }

  Future<FinanceRecordDetail> record(int id, {required bool cash}) async {
    _require();
    final value =
        await repository.record(planId, id, cash: cash, ownCash: ownCash);
    _require();
    return value;
  }

  Future<SignedPrivateFile> download(int proofId) async {
    _require();
    final file = await repository.downloadFinanceProof(proofId);
    _require();
    if (!file.fresh) {
      throw const AppFailure(AppStrings.mediaStorageUnavailable);
    }
    return file;
  }

  Future<PageData<FinanceBookRow>> _book(FinanceBookKind kind, int page) async {
    _require();
    final value = await repository.book(planId, kind, page);
    _require();
    return value;
  }

  PagedController<FinanceBookRow> pages(FinanceBookKind kind) =>
      PagedController((page) => _book(kind, page),
          identity: (row) => kind == FinanceBookKind.contributions
              ? (row.kind, row.id)
              : row.id);
}

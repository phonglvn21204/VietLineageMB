import 'package:flutter/foundation.dart';

import '../../domain/failure.dart';
import '../../domain/models/family_tree.dart';
import '../../domain/models/page_data.dart';
import '../../domain/models/request_center.dart';
import '../../domain/repositories/request_center_repository.dart';
import '../../domain/utils/vietnamese_search.dart';
import '../../shared_ui/constants/app_strings.dart';

class RequestCenterController extends ChangeNotifier {
  RequestCenterController(this.repository, {required this.userId});
  final int userId;
  final RequestCenterRepository repository;
  bool loading = false, queueAllowed = false, _disposed = false;
  int _generation = 0;
  String? reportsError, queueError, proposalsError;
  List<FeedbackReport> mine = const [], queue = const [];
  List<FeedbackProposal> proposals = const [];
  List<FamilyTree> trees = const [];
  bool _current(int generation) =>
      !_disposed && repository.active && generation == _generation;

  Future<List<T>> _all<T>(Future<PageData<T>> Function(int) fetch,
      int Function(T) key, int generation) async {
    final values = <int, T>{};
    for (var page = 0; page < 100; page++) {
      final result = await fetch(page);
      if (!_current(generation)) {
        throw const AppFailure(AppStrings.sessionChanged);
      }
      for (final item in result.items) {
        values[key(item)] = item;
      }
      if (result.last) return List.unmodifiable(values.values);
    }
    throw const AppFailure(AppStrings.feedbackResultsIncomplete);
  }

  Future<void> open() async {
    if (_disposed || !repository.active) return;
    final generation = ++_generation;
    loading = true;
    reportsError = queueError = proposalsError = null;
    queueAllowed = false;
    mine = queue = const [];
    proposals = const [];
    trees = const [];
    notifyListeners();
    await Future.wait([
      () async {
        try {
          final values = await _all<FeedbackReport>((page) async {
            final data = await repository.reports(page);
            if (data == null) throw const AppFailure(AppStrings.forbidden);
            return data;
          }, (item) => item.id, generation);
          if (_current(generation)) mine = values;
        } catch (error) {
          if (_current(generation)) reportsError = displayError(error);
        }
      }(),
      () async {
        try {
          final first = await repository.reports(0, queue: true);
          if (!_current(generation) || first == null) return;
          queueAllowed = true;
          final values = await _all<FeedbackReport>((page) async {
            if (page == 0) return first;
            final result = await repository.reports(page, queue: true);
            if (result == null) throw const AppFailure(AppStrings.forbidden);
            return result;
          }, (item) => item.id, generation);
          if (_current(generation)) queue = values;
        } catch (error) {
          if (_current(generation)) {
            queueError = displayError(error);
            queue = const [];
          }
        }
      }(),
      () async {
        try {
          final available = await _all<FamilyTree>(
              repository.trees, (item) => item.id, generation);
          final values = <FeedbackProposal>[];
          for (final tree in available) {
            values.addAll(await _all<FeedbackProposal>(
                (page) => repository.proposals(tree.id, page),
                (item) => item.id,
                generation));
          }
          if (_current(generation)) {
            trees = available;
            proposals = List.unmodifiable(
                values.where((item) => item.proposerId == userId));
          }
        } catch (error) {
          if (_current(generation)) proposalsError = displayError(error);
        }
      }(),
    ]);
    if (_current(generation)) {
      loading = false;
      notifyListeners();
    }
  }

  bool reportMatches(FeedbackReport item, String query, String status) =>
      (status.isEmpty || item.status == status) &&
      foldVietnamese([
        AppStrings.reportNumber(item.id),
        item.subject,
        item.description,
        if (item.targetType != null)
          AppStrings.feedbackTargetType(item.targetType!)
      ].whereType<String>().join(' '))
          .contains(foldVietnamese(query.trim()));

  bool proposalMatches(
          FeedbackProposal item, String query, String status, int treeId) =>
      (status.isEmpty || item.status == status) &&
      (treeId == 0 || item.treeId == treeId) &&
      foldVietnamese([item.title, item.description, ...item.values.values]
              .whereType<String>()
              .join(' '))
          .contains(foldVietnamese(query.trim()));

  int? get waitingCount => loading ||
          reportsError != null ||
          proposalsError != null
      ? null
      : mine.where((item) => item.waiting).length +
          proposals.where((item) => item.waiting).length;
  int? get resolvedCount =>
      loading || reportsError != null || proposalsError != null
          ? null
          : mine.where((item) => !item.waiting).length +
              proposals.where((item) => !item.waiting).length;
  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}

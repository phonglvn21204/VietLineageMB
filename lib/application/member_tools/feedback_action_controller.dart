import 'package:flutter/foundation.dart';

import '../../domain/models/family_member_detail.dart';
import '../../domain/models/request_center.dart';
import '../../domain/repositories/request_center_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'member_tools_controller.dart';

class FeedbackActionController extends ChangeNotifier {
  FeedbackActionController(this.repository);
  final RequestCenterRepository repository;
  bool busy = false, uncertain = false, _disposed = false;
  String? error;
  FamilyMemberDetail? member;
  (String, String, String)? _reportAttempt;
  bool get active => !_disposed && repository.active;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadMember(int treeId, int id) async {
    if (!active || busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      final loaded = await repository.member(treeId, id);
      if (active) member = loaded;
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<bool> submitReport(
      FeedbackTarget target, String reason, String description) async {
    if (!active || busy) return false;
    final trimmed = description.trim();
    final previous = _reportAttempt;
    final requestId =
        previous != null && previous.$1 == reason && previous.$2 == trimmed
            ? previous.$3
            : MemberToolsController.requestId();
    _reportAttempt = (reason, trimmed, requestId);
    busy = true;
    error = null;
    _notify();
    try {
      await repository.submitReport(target, reason, trimmed, requestId);
      return active;
    } catch (cause) {
      if (active) error = displayError(cause);
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<bool> submitProposal(MemberSuggestion suggestion) async {
    if (!active || busy || uncertain || !suggestion.valid) return false;
    busy = true;
    error = null;
    _notify();
    try {
      await repository.propose(suggestion);
      return active;
    } on ProposalSubmissionUncertain {
      uncertain = true;
      error = AppStrings.feedbackSubmitUncertain;
      return false;
    } catch (cause) {
      if (active) error = displayError(cause);
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

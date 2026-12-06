import '../models/family_tree.dart';
import '../models/family_member_detail.dart';
import '../models/page_data.dart';
import '../models/request_center.dart';

abstract interface class RequestCenterRepository {
  bool get active;
  Future<PageData<FeedbackReport>?> reports(int page, {bool queue = false});
  Future<PageData<FamilyTree>> trees(int page);
  Future<PageData<FeedbackProposal>> proposals(int treeId, int page);
  Future<FamilyMemberDetail> member(int treeId, int id);
  Future<void> submitReport(FeedbackTarget target, String reason,
      String description, String requestId);
  Future<void> propose(MemberSuggestion input);
}

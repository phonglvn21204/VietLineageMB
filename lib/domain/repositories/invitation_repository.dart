import '../models/invitation.dart';
import '../models/page_data.dart';

abstract interface class InvitationRepository {
  Future<PageData<ClanInvitation>> myInvitations(int page);

  Future<ClanInvitation> lookupByCode(String code);

  Future<ClanInvitation> accept(String code);

  Future<ClanInvitation> decline(String code);
}

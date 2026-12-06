import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/invitation.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/invitation_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/invitation_mapper.dart';
import '../mappers/json_reader.dart';

class RestInvitationRepository implements InvitationRepository {
  RestInvitationRepository(this.api);

  final ApiClient api;

  String _cleanCode(String code) =>
      code.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

  @override
  Future<PageData<ClanInvitation>> myInvitations(int page) async => decodePage(
        await api.get(ApiEndpoints.myInvitations, query: pageQuery(page)),
        decodeInvitation,
      );

  @override
  Future<ClanInvitation> lookupByCode(String code) async {
    final normalized = _cleanCode(code);
    try {
      final data =
          jsonObject(await api.get(ApiEndpoints.invitationByCode(normalized)));
      return decodeInvitation(data);
    } on ApiError catch (error) {
      throw _mapInviteError(error);
    }
  }

  @override
  Future<ClanInvitation> accept(String code) async {
    final normalized = _cleanCode(code);
    try {
      final data = jsonObject(
          await api.postEmpty(ApiEndpoints.acceptInvitation(normalized)));
      return decodeInvitation(data);
    } on ApiError catch (error) {
      throw _mapInviteError(error);
    }
  }

  @override
  Future<ClanInvitation> decline(String code) async {
    final normalized = _cleanCode(code);
    try {
      final data = jsonObject(
          await api.postEmpty(ApiEndpoints.declineInvitation(normalized)));
      return decodeInvitation(data);
    } on ApiError catch (error) {
      throw _mapInviteError(error);
    }
  }

  AppFailure _mapInviteError(ApiError error) {
    if (error.status == 404) {
      return const AppFailure(AppStrings.inviteCodeNotFound);
    }
    if (error.status == 403) {
      return const AppFailure(AppStrings.inviteNotForAccount);
    }
    if (error.status == 409) {
      return const AppFailure(AppStrings.inviteAlreadyHandled);
    }
    return error;
  }
}

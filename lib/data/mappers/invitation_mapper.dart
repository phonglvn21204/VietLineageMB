import '../../domain/failure.dart';
import '../../domain/models/invitation.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'json_reader.dart';

ClanInvitation decodeInvitation(Map<String, dynamic> json) {
  final rawExpiry = optionalText(json, 'expiredAt');
  final inviter = json['inviterId'];
  final invitee = json['inviteeId'];
  if (inviter != null && inviter is! int) {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  if (invitee != null && invitee is! int) {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  return ClanInvitation(
    id: positiveId(json, 'id'),
    clanId: positiveId(json, 'clanId'),
    inviterId: inviter as int?,
    inviteeEmail: requiredField<String>(json, 'inviteeEmail'),
    inviteeId: invitee as int?,
    inviteCode: requiredField<String>(json, 'inviteCode'),
    status: requiredField<String>(json, 'status'),
    expiredAt: rawExpiry == null ? null : DateTime.tryParse(rawExpiry),
  );
}

ResetOtpSession decodeResetOtpSession(Map<String, dynamic> json) {
  final token = requiredField<String>(json, 'resetToken').trim();
  if (token.isEmpty) {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  final expiresRaw = json['expiresIn'];
  final expiresIn = expiresRaw is int ? expiresRaw : 0;
  return ResetOtpSession(resetToken: token, expiresIn: expiresIn);
}

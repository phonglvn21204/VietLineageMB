import '../../domain/failure.dart';
import '../../domain/models/bank_hub.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'json_reader.dart';

Never _invalid() => throw const AppFailure(AppStrings.invalidResponse);

int _version(Map<String, dynamic> j, String key) {
  final value = requiredField<int>(j, key);
  if (value < 0) _invalid();
  return value;
}

String _choice(Map<String, dynamic> j, String key, Set<String> choices) {
  final value = requiredField<String>(j, key);
  if (!choices.contains(value)) _invalid();
  return value;
}

DateTime? _instant(String? value) {
  if (value == null) return null;
  if (!RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(value)) _invalid();
  final parsed = DateTime.tryParse(value);
  if (parsed == null) _invalid();
  return parsed;
}

BankHubStatus decodeBankStatus(Map<String, dynamic> j) => BankHubStatus(
    enabled: requiredField<bool>(j, 'enabled'),
    environment: _choice(j, 'environment', {'SANDBOX', 'LIVE'}),
    version: _version(j, 'version'),
    state: _choice(j, 'state',
        {'DISCONNECTED', 'PENDING', 'CONNECTED', 'REAUTHORIZATION_REQUIRED'}),
    authorizationRequired: requiredField<bool>(j, 'authorizationRequired'),
    pendingUntil: _instant(optionalText(j, 'pendingUntil')));

BankHubAccount decodeBankAccount(Map<String, dynamic> j) => BankHubAccount(
    id: positiveId(j, 'id'),
    version: _version(j, 'version'),
    bankCode: requiredField<String>(j, 'bankCode'),
    maskedAccountNumber: requiredField<String>(j, 'maskedAccountNumber'),
    holderName: requiredField<String>(j, 'holderName'),
    state: _choice(j, 'state', {'ACTIVE', 'INACTIVE', 'UNLINKED', 'SUSPENDED'}),
    authorizedByCurrentOwner:
        requiredField<bool>(j, 'authorizedByCurrentOwner'),
    fundAccountId:
        j['fundAccountId'] == null ? null : positiveId(j, 'fundAccountId'));

BankHostedLink decodeBankLink(
    Map<String, dynamic> j, String environment, BankLinkPurpose purpose) {
  final uri = Uri.tryParse(requiredField<String>(j, 'hostedLinkUrl'));
  final host = environment == 'SANDBOX'
      ? 'bankhub-sandbox.sepay.vn'
      : environment == 'LIVE'
          ? 'bankhub.sepay.vn'
          : null;
  if (host == null ||
      uri == null ||
      uri.scheme != 'https' ||
      uri.host != host ||
      uri.hasPort ||
      uri.userInfo.isNotEmpty ||
      requiredField<String>(j, 'purpose') != purpose.wire) {
    _invalid();
  }
  return BankHostedLink(
      connectionVersion: _version(j, 'connectionVersion'),
      purpose: purpose,
      url: uri,
      expiresAt: _instant(requiredField<String>(j, 'expiresAt'))!);
}

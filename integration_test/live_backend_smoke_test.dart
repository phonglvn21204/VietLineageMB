import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vietlineage_mobile/api_client/api_config.dart';
import 'package:vietlineage_mobile/app/app_dependencies.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/session_store/session_store.dart';

/// No fixture credentials are committed. All requests use production adapters,
/// but the suite deliberately accepts only a local, isolated test backend.
class _TestSession implements SessionStore {
  TokenPair? _tokens;
  @override
  Future<TokenPair?> read() async => _tokens;
  @override
  Future<void> write(TokenPair tokens) async => _tokens = tokens;
  @override
  Future<void> clear() async => _tokens = null;
}

const _isolated = bool.fromEnvironment('QA_ISOLATED');
const _ownerEmail = String.fromEnvironment('QA_OWNER_EMAIL');
const _ownerPassword = String.fromEnvironment('QA_OWNER_PASSWORD');
const _memberEmail = String.fromEnvironment('QA_MEMBER_EMAIL');
const _memberPassword = String.fromEnvironment('QA_MEMBER_PASSWORD');
const _clan = int.fromEnvironment('QA_CLAN_ID');
const _publishedEvent = int.fromEnvironment('QA_EVENT_ID');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('real owner and member can read the same isolated clan',
      (tester) async {
    final origin = Uri.parse(ApiConfig.origin);
    expect(_isolated, isTrue,
        reason: 'QA_ISOLATED=true must attest a disposable backend/database.');
    expect(
        ['10.0.2.2', '127.0.0.1', 'localhost'].contains(origin.host), isTrue);
    expect(_clan > 0 && _publishedEvent > 0, isTrue);
    expect(
        _ownerEmail.isNotEmpty &&
            _ownerPassword.isNotEmpty &&
            _memberEmail.isNotEmpty &&
            _memberPassword.isNotEmpty,
        isTrue);
    expect(_ownerEmail.toLowerCase() != _memberEmail.toLowerCase(), isTrue);

    final owner = AppDependencies(store: _TestSession());
    final member = AppDependencies(store: _TestSession());
    try {
      await owner.auth.login(_ownerEmail, _ownerPassword);
      await member.auth.login(_memberEmail, _memberPassword);
      final ownerAccount = owner.auth.account;
      final memberAccount = member.auth.account;
      expect(ownerAccount, isNotNull, reason: 'Owner login failed');
      expect(memberAccount, isNotNull, reason: 'Member login failed');
      expect(ownerAccount!.id != memberAccount!.id, isTrue);
      expect(await owner.eventFeatures.isOwner(_clan), isTrue);
      expect(await member.eventFeatures.isOwner(_clan), isFalse);
      expect((await member.clans.clan(_clan)).id, _clan);
      expect((await member.account.fetchAccount()).id, memberAccount.id);
      expect((await member.eventFeatures.detail(_clan, _publishedEvent)).status,
          'PUBLISHED');
      expect((await owner.eventFeatures.detail(_clan, _publishedEvent)).id,
          _publishedEvent);
      await member.trees.trees(_clan, 0);
      await member.events.events(_clan, 0);
      await member.eventFeatures.inbox(0);
      await member.memberTools.albums(_clan, 0, '');
      await member.memberTools.reports(0);
      await member.donations(_clan, memberAccount.id).campaigns(0);
      await member.donations(_clan, memberAccount.id).mine(0);
      await member.donationNotices().inbox(0);
    } finally {
      await owner.auth.logout();
      await member.auth.logout();
      owner.dispose();
      member.dispose();
    }
  });
}

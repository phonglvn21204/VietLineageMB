import '../../api_client/api_client.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/subscription.dart';
import '../../domain/repositories/subscription_repository.dart';
import '../../session_store/financial_intent_store.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../../shared_ui/constants/subscription_strings.dart';
import '../mappers/json_reader.dart';

class RestSubscriptionRepository implements SubscriptionRepository {
  RestSubscriptionRepository(this.api, this.guard, this.clanId, this.userId)
      : _epoch = api.sessionEpoch;
  final ApiClient api;
  final FinancialIntentGuard guard;
  @override
  final int clanId;
  final int userId, _epoch;
  @override
  bool get active => api.sessionEpoch == _epoch;
  void _require() => api.requireSessionEpoch(_epoch);
  String get _currentPath => '/clans/$clanId/subscription';
  String get _ordersPath => '/clans/$clanId/subscription-orders';

  Future<dynamic> _get(String path, {Map<String, dynamic>? query}) async {
    _require();
    final raw = await api.get(path, query: query);
    _require();
    return raw;
  }

  int _count(Map<String, dynamic> j, String key) {
    final v = requiredField<int>(j, key);
    if (v < 0) throw const AppFailure(AppStrings.invalidResponse);
    return v;
  }

  num _money(Map<String, dynamic> j, String key) {
    final v = requiredField<num>(j, key);
    if (!v.isFinite || v < 0 || v > 9999999999) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return v;
  }

  DateTime? _instant(Map<String, dynamic> j, String key) {
    final value = optionalText(j, key);
    if (value == null) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null || !parsed.isUtc) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return parsed;
  }

  ClanSubscription _current(Map<String, dynamic> j) {
    if (positiveId(j, 'clanId') != clanId) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return ClanSubscription(
        clanId: clanId,
        planCode: requiredField<String>(j, 'planCode'),
        maxTrees: _count(j, 'maxTrees'),
        maxMembers: _count(j, 'maxMembers'),
        periodId:
            j['lastPeriodId'] == null ? null : positiveId(j, 'lastPeriodId'),
        startsAt: _instant(j, 'startsAt'),
        endsAt: _instant(j, 'endsAt'),
        paidThrough: _instant(j, 'paidThrough'),
        cancelledAt: _instant(j, 'cancellationRequestedAt'));
  }

  SubscriptionPlan _plan(Map<String, dynamic> j) {
    final code = requiredField<String>(j, 'code');
    if (!RegExp(r'^[A-Za-z0-9_-]{2,100}$').hasMatch(code)) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return SubscriptionPlan(
        code: code,
        name: requiredField<String>(j, 'name'),
        description: optionalText(j, 'description'),
        price: _money(j, 'price'),
        currency: requiredField<String>(j, 'currency'),
        days: positiveId(j, 'durationDays'),
        maxTrees: _count(j, 'maxTrees'),
        maxMembers: _count(j, 'maxMembers'),
        maxRetro: _count(j, 'maxRetroRestorations'),
        version: _count(j, 'version'));
  }

  SubscriptionOrder _order(Map<String, dynamic> j, {int? expectedId}) {
    final id = positiveId(j, 'id');
    if (positiveId(j, 'clanId') != clanId ||
        (expectedId != null && id != expectedId)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    final amount = _money(j, 'amount');
    final state = requiredField<String>(j, 'state');
    final expiry = _instant(j, 'paymentExpiresAt');
    if (expiry == null ||
        !{'PENDING', 'PAID', 'CANCELLED', 'EXPIRED', 'PAYMENT_REVIEW'}
            .contains(state)) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    SubscriptionTransfer? transfer;
    if (j['transfer'] != null &&
        j['paymentProvider'] == 'SEPAY' &&
        state == 'PENDING') {
      final t = jsonObject(j['transfer']);
      final environment = requiredField<String>(t, 'environment');
      final transferAmount = _money(t, 'amount');
      if (!{'SANDBOX', 'LIVE'}.contains(environment) ||
          amount != transferAmount) {
        throw const AppFailure(AppStrings.invalidResponse);
      }
      transfer = SubscriptionTransfer(
          environment: environment,
          bank: requiredField<String>(t, 'bankCode'),
          account: requiredField<String>(t, 'accountNumber'),
          holder: requiredField<String>(t, 'holderName'),
          amount: transferAmount,
          content: requiredField<String>(t, 'transferContent'),
          qr: subscriptionQrUri(optionalText(t, 'qrUrl')));
    }
    return SubscriptionOrder(
        id: id,
        clanId: clanId,
        code: requiredField<String>(j, 'orderCode'),
        planCode: requiredField<String>(j, 'planCode'),
        amount: amount,
        currency: requiredField<String>(j, 'currency'),
        state: state,
        version: _count(j, 'version'),
        expiresAt: expiry,
        transfer: transfer,
        paymentUrl: j['paymentProvider'] == 'VNPAY' && state == 'PENDING'
            ? subscriptionCheckoutUri(optionalText(j, 'paymentUrl'))
            : null);
  }

  @override
  Future<ClanSubscription> current() async =>
      _current(jsonObject(await _get(_currentPath)));

  @override
  Future<SubscriptionUsage?> usage() async {
    try {
      final j = jsonObject(await _get('$_currentPath/usage'));
      final retro = j['retro'] == null ? null : jsonObject(j['retro']);
      return SubscriptionUsage(
          current: _current(jsonObject(j['subscription'])),
          trees: _count(j, 'treeCount'),
          members: _count(j, 'memberCount'),
          retroLimit: retro == null ? null : _count(retro, 'limit'),
          retroConsumed: retro == null ? null : _count(retro, 'consumed'),
          retroReserved: retro == null ? null : _count(retro, 'reserved'),
          retroRemaining: retro == null ? null : _count(retro, 'remaining'));
    } on ApiError catch (e) {
      if (e.status == 403 || e.status == 404) return null;
      rethrow;
    }
  }

  @override
  Future<List<SubscriptionPlan>> plans() async {
    final raw = await _get('/subscriptions');
    if (raw is! List) throw const AppFailure(AppStrings.invalidResponse);
    final all = raw.map((v) => _plan(jsonObject(v))).toList();
    final commercial = all
        .where((p) =>
            !p.code.toLowerCase().contains('sandbox') &&
            !(p.description ?? '').toLowerCase().contains('thử nghiệm backend'))
        .toList();
    return List.unmodifiable(commercial.isEmpty ? all : commercial);
  }

  @override
  Future<List<SubscriptionOrder>> orders() async =>
      decodePage(await _get(_ordersPath, query: pageQuery(0)), (j) => _order(j))
          .items;

  @override
  Future<SubscriptionOrder> order(int id) async =>
      _order(jsonObject(await _get('$_ordersPath/$id')), expectedId: id);

  Future<void> _owner() async {
    if (await usage() == null) throw const AppFailure(AppStrings.forbidden);
    _require();
  }

  @override
  Future<SubscriptionOrder> create(SubscriptionPlan plan) async {
    await _owner();
    final body = <String, dynamic>{
      'planCode': plan.code,
      'planVersion': plan.version
    };
    try {
      return await guard.send(
          slot: 'subscription.$userId.$clanId',
          body: body,
          requireSession: _require,
          definitelyRejected: (e) =>
              e is ApiError && [400, 403, 404, 415, 422].contains(e.status),
          request: (key) async {
            final raw = await api.post(_ordersPath, body, idempotencyKey: key);
            _require();
            final result = _order(jsonObject(raw));
            if (result.planCode != plan.code) {
              throw const AppFailure(AppStrings.scopeMismatch);
            }
            return result;
          });
    } on FinancialIntentBlocked {
      throw const AppFailure(SubscriptionStrings.uncertain);
    }
  }

  @override
  Future<void> cancelOrder(SubscriptionOrder order) async {
    if (order.clanId != clanId || !order.pending) {
      throw const AppFailure(AppStrings.conflict);
    }
    await _owner();
    final result = _order(
        jsonObject(await api.post(
            '$_ordersPath/${order.id}/cancel', {'version': order.version})),
        expectedId: order.id);
    _require();
    if (result.state != 'CANCELLED' && result.state != 'EXPIRED') {
      throw const AppFailure(AppStrings.invalidResponse);
    }
  }

  @override
  Future<void> cancelPeriod(ClanSubscription current) async {
    if (current.clanId != clanId || current.periodId == null || current.free) {
      throw const AppFailure(AppStrings.conflict);
    }
    await _owner();
    _current(jsonObject(await api
        .post('$_currentPath/cancel', {'periodId': current.periodId})));
    _require();
  }
}

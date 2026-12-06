import 'package:flutter/foundation.dart';

import '../../domain/models/subscription.dart';
import '../../domain/repositories/subscription_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../../shared_ui/constants/subscription_strings.dart';

class SubscriptionController extends ChangeNotifier {
  SubscriptionController(this.repository);
  final SubscriptionRepository repository;
  bool busy = false, _disposed = false;
  String? error;
  ClanSubscription? current;
  SubscriptionUsage? usage;
  List<SubscriptionPlan> plans = const [];
  List<SubscriptionOrder> orders = const [];
  bool get active => !_disposed && repository.active;
  bool get owner => usage != null;
  bool get hasPending => orders.any((o) => o.pending);
  void _notify() {
    if (active) notifyListeners();
  }

  Future<void> _read() async {
    final currentValue = await repository.current();
    final catalog = await repository.plans();
    final quota = await repository.usage();
    final history =
        quota == null ? <SubscriptionOrder>[] : await repository.orders();
    if (!active) return;
    current = quota?.current ?? currentValue;
    usage = quota;
    plans = catalog;
    orders = history;
  }

  Future<void> load() async {
    if (!active || busy) return;
    busy = true;
    error = null;
    usage = null;
    orders = const [];
    _notify();
    try {
      await _read();
    } catch (e) {
      if (active) error = displayError(e);
    } finally {
      busy = false;
      _notify();
    }
  }

  String? blocked(SubscriptionPlan plan) {
    if (!owner) return SubscriptionStrings.ownerOnly;
    if (current == null || error != null || busy) {
      return SubscriptionStrings.unavailable;
    }
    if (hasPending) return SubscriptionStrings.pending;
    if (!current!.free && current!.planCode != plan.code) {
      return SubscriptionStrings.differentPlan;
    }
    return null;
  }

  Future<T?> _action<T>(Future<T> Function() action) async {
    if (!active || busy || !owner || error != null) return null;
    busy = true;
    error = null;
    _notify();
    try {
      final value = await action();
      if (!active) return null;
      await _read();
      return active ? value : null;
    } catch (e) {
      if (active) error = displayError(e);
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<SubscriptionOrder?> buy(SubscriptionPlan plan) {
    if (blocked(plan) != null ||
        !plans.any((p) => p.code == plan.code && p.version == plan.version)) {
      return Future.value(null);
    }
    return _action(() => repository.create(plan));
  }

  Future<SubscriptionOrder?> check(SubscriptionOrder order) =>
      _action(() => repository.order(order.id));
  Future<void> cancel(SubscriptionOrder order) async {
    await _action(() async {
      await repository.cancelOrder(order);
      return true;
    });
  }

  Future<void> endPeriod() async {
    final value = current;
    if (value == null ||
        value.free ||
        value.periodId == null ||
        value.cancelledAt != null) {
      return;
    }
    await _action(() async {
      await repository.cancelPeriod(value);
      return true;
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

import '../models/subscription.dart';

abstract interface class SubscriptionRepository {
  bool get active;
  int get clanId;
  Future<ClanSubscription> current();
  Future<SubscriptionUsage?> usage();
  Future<List<SubscriptionPlan>> plans();
  Future<List<SubscriptionOrder>> orders();
  Future<SubscriptionOrder> order(int id);
  Future<SubscriptionOrder> create(SubscriptionPlan plan);
  Future<void> cancelOrder(SubscriptionOrder order);
  Future<void> cancelPeriod(ClanSubscription current);
}

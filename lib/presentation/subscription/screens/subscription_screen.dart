import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../application/subscription/subscription_controller.dart';
import '../../../domain/models/subscription.dart';
import '../../../domain/repositories/subscription_repository.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/subscription_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

String _count(num value) {
  final parts = value.toString().split('.');
  final whole =
      parts.first.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return parts.length == 2 && parts.last != '0'
      ? '$whole,${parts.last}'
      : whole;
}

String _money(num value, String currency) =>
    '${_count(value)} ${currency == 'VND' ? 'đ' : currency}';
String _moment(DateTime? date) {
  if (date == null) return '—';
  final t = date.toUtc().add(const Duration(hours: 7));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)} ${two(t.day)}/${two(t.month)}/${t.year}';
}

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key, required this.repository});
  final SubscriptionRepository repository;
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  late final controller = SubscriptionController(widget.repository);
  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
                title: Text(title),
                content: Text(message),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: const Text(AppStrings.cancel)),
                  FilledButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: const Text(AppStrings.confirm)),
                ],
              )) ==
      true;

  Future<void> _buy(SubscriptionPlan plan) async {
    final confirmed = await _confirm(SubscriptionStrings.payment,
        '${plan.name} · ${_money(plan.price, plan.currency)} / ${plan.days} ngày. ${SubscriptionStrings.catalogHint}');
    if (!mounted || !confirmed) return;
    final order = await controller.buy(plan);
    if (mounted && order != null) await _showOrder(order);
  }

  Future<void> _openOrder(SubscriptionOrder order) async {
    final fresh = await controller.check(order);
    if (mounted && fresh != null) await _showOrder(fresh);
  }

  Future<void> _showOrder(SubscriptionOrder order) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) =>
            _OrderScreen(repository: widget.repository, order: order)));
    if (mounted) await controller.load();
  }

  Future<void> _cancelOrder(SubscriptionOrder order) async {
    final confirmed = await _confirm(SubscriptionStrings.cancelOrder,
        'Hủy đơn ${order.code}? Không chuyển khoản bằng mã của đơn đã hủy.');
    if (mounted && confirmed) await controller.cancel(order);
  }

  Future<void> _cancelPeriod() async {
    final confirmed = await _confirm(
        SubscriptionStrings.cancelPeriod, SubscriptionStrings.cancelHint);
    if (mounted && confirmed) await controller.endPeriod();
  }

  String _name(String code) {
    if (code == 'FREE') return 'Gói miễn phí';
    for (final plan in controller.plans) {
      if (plan.code == code) return plan.name;
    }
    return 'Gói trả phí';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final current = c.current;
        final quota = c.usage;
        return Scaffold(
          appBar:
              AppBar(title: const Text(SubscriptionStrings.title), actions: [
            IconButton(
                onPressed: c.busy ? null : c.load,
                tooltip: SubscriptionStrings.check,
                icon: const Icon(Icons.refresh))
          ]),
          body: SafeArea(
              child: RefreshIndicator(
                  onRefresh: c.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSizes.medium),
                    children: [
                      const Text(SubscriptionStrings.intro),
                      const SizedBox(height: AppSizes.gap),
                      if (c.busy) const LinearProgressIndicator(),
                      if (c.error case final message?)
                        ErrorRetryView(
                            message: message, onRetry: c.busy ? null : c.load),
                      if (current != null) ...[
                        _Panel(children: [
                          Row(children: [
                            const Icon(Icons.workspace_premium_outlined,
                                color: AppColors.goldText, size: 32),
                            const SizedBox(width: AppSizes.gap),
                            Expanded(
                                child: Text(SubscriptionStrings.current,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall)),
                          ]),
                          const SizedBox(height: AppSizes.small),
                          Text(_name(current.planCode),
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(color: AppColors.green)),
                          const Text('Đang sử dụng',
                              style: TextStyle(color: AppColors.success)),
                          if (current.startsAt != null &&
                              current.endsAt != null)
                            Text(
                                'Hiệu lực: ${_moment(current.startsAt)} – ${_moment(current.endsAt)}'),
                          Text(
                              'Tối đa ${_count(current.maxTrees)} cây gia phả và ${_count(current.maxMembers)} hồ sơ.'),
                          if (current.paidThrough != null)
                            Text(
                                'Đã thanh toán đến ${_moment(current.paidThrough)}.'),
                          if (current.cancelledAt != null)
                            Text(
                                'Đã hẹn hủy khi hết hạn. Quyền lợi giữ đến ${_moment(current.paidThrough ?? current.endsAt)}.')
                          else if (c.owner &&
                              !current.free &&
                              current.periodId != null)
                            OutlinedButton(
                                onPressed: c.busy || c.error != null
                                    ? null
                                    : _cancelPeriod,
                                child: const Text(
                                    SubscriptionStrings.cancelPeriod)),
                        ]),
                        const SizedBox(height: AppSizes.large),
                        const _Heading(SubscriptionStrings.usage),
                        if (quota == null)
                          const Text(SubscriptionStrings.ownerOnly)
                        else ...[
                          _UsageTile(
                              label: 'Cây gia phả',
                              icon: Icons.account_tree_outlined,
                              used: quota.trees,
                              limit: current.maxTrees),
                          _UsageTile(
                              label: 'Hồ sơ thành viên',
                              icon: Icons.people_outline,
                              used: quota.members,
                              limit: current.maxMembers),
                          if (quota.retroLimit != null &&
                              quota.retroConsumed != null)
                            _UsageTile(
                                label: 'Phục hồi ảnh AI',
                                icon: Icons.auto_awesome_outlined,
                                used: quota.retroConsumed!,
                                limit: quota.retroLimit!,
                                note:
                                    'Còn ${_count(quota.retroRemaining ?? 0)} lượt · đang giữ ${_count(quota.retroReserved ?? 0)} lượt'),
                          const Text(
                              'Tính cả hồ sơ lưu trữ. Vượt hạn mức chỉ chặn tạo mới, không xóa dữ liệu.'),
                        ],
                        const SizedBox(height: AppSizes.large),
                        const _Heading(SubscriptionStrings.catalog),
                        const Text(SubscriptionStrings.catalogHint),
                        if (c.plans.isEmpty && !c.busy)
                          const EmptyState(
                              message: SubscriptionStrings.noPlans),
                        for (final plan in c.plans)
                          _PlanTile(
                              plan: plan,
                              renew: current.planCode == plan.code,
                              blocked: c.blocked(plan),
                              onBuy: () => _buy(plan)),
                        if (c.owner) ...[
                          const SizedBox(height: AppSizes.large),
                          const _Heading(SubscriptionStrings.orders),
                          const Text(SubscriptionStrings.orderHint),
                          if (c.orders.isEmpty)
                            const EmptyState(
                                message: SubscriptionStrings.noOrders),
                          for (final order in c.orders)
                            _Panel(children: [
                              Text('${_name(order.planCode)} · ${order.code}',
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                              Text(_money(order.amount, order.currency)),
                              Text(SubscriptionStrings.status(order.state)),
                              if (order.pending)
                                Text(
                                    'Hạn thanh toán: ${_moment(order.expiresAt)}'),
                              OutlinedButton(
                                  onPressed: c.busy || c.error != null
                                      ? null
                                      : () => _openOrder(order),
                                  child: Text(order.pending
                                      ? SubscriptionStrings.payment
                                      : SubscriptionStrings.check)),
                              if (order.pending)
                                TextButton(
                                    onPressed: c.busy || c.error != null
                                        ? null
                                        : () => _cancelOrder(order),
                                    child: const Text(
                                        SubscriptionStrings.cancelOrder)),
                            ]),
                        ],
                      ],
                      const SizedBox(height: AppSizes.large),
                      const _Heading(SubscriptionStrings.rules),
                      _Panel(children: [
                        for (final item in SubscriptionStrings.rulesData)
                          ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              title: Text(item.$1),
                              children: [
                                Padding(
                                    padding: const EdgeInsets.only(
                                        bottom: AppSizes.small),
                                    child: Text(item.$2))
                              ]),
                      ]),
                      const Text(
                          'Chủ dòng họ hiện tại quản lý gói và đơn mua, kể cả sau khi chuyển giao quyền sở hữu.'),
                    ],
                  ))),
        );
      });
}

class _Heading extends StatelessWidget {
  const _Heading(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.small),
      child: Text(label,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(color: AppColors.green)));
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.symmetric(vertical: AppSizes.small),
      child: Padding(
          padding: const EdgeInsets.all(AppSizes.medium),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children)));
}

class _UsageTile extends StatelessWidget {
  const _UsageTile(
      {required this.label,
      required this.icon,
      required this.used,
      required this.limit,
      this.note});
  final String label;
  final IconData icon;
  final int used, limit;
  final String? note;
  @override
  Widget build(BuildContext context) => _Panel(children: [
        Row(children: [
          Icon(icon, color: AppColors.goldText),
          const SizedBox(width: AppSizes.small),
          Expanded(child: Text(label))
        ]),
        const SizedBox(height: AppSizes.small),
        Text('${_count(used)} / ${_count(limit)}',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSizes.small),
        LinearProgressIndicator(
            value: subscriptionRatio(used, limit),
            color: AppColors.gold,
            backgroundColor: AppColors.greenSoft),
        if (note != null) Text(note!),
      ]);
}

class _PlanTile extends StatelessWidget {
  const _PlanTile(
      {required this.plan,
      required this.renew,
      required this.blocked,
      required this.onBuy});
  final SubscriptionPlan plan;
  final bool renew;
  final String? blocked;
  final VoidCallback onBuy;
  @override
  Widget build(BuildContext context) => _Panel(children: [
        const Align(
            alignment: Alignment.centerLeft,
            child: Icon(Icons.workspace_premium_outlined,
                color: AppColors.goldText, size: 32)),
        const SizedBox(height: AppSizes.small),
        Text(plan.name, style: Theme.of(context).textTheme.titleLarge),
        if (plan.description != null) Text(plan.description!),
        const SizedBox(height: AppSizes.medium),
        Text(_money(plan.price, plan.currency),
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(color: AppColors.green)),
        Text('/ ${plan.days} ngày'),
        const Divider(),
        for (final line in [
          'Tối đa ${_count(plan.maxTrees)} cây gia phả',
          'Tối đa ${_count(plan.maxMembers)} hồ sơ thành viên',
          '${_count(plan.maxRetro)} lượt phục hồi ảnh AI',
          'Hiệu lực ${plan.days} ngày từ khi kích hoạt',
        ])
          Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSizes.tiny),
              child: Row(children: [
                const Icon(Icons.check, color: AppColors.goldText),
                const SizedBox(width: AppSizes.small),
                Expanded(child: Text(line))
              ])),
        const SizedBox(height: AppSizes.gap),
        FilledButton(
            onPressed: blocked == null ? onBuy : null,
            child: Text(
                renew ? SubscriptionStrings.renew : SubscriptionStrings.buy)),
        if (blocked != null) Text(blocked!),
      ]);
}

class _OrderScreen extends StatefulWidget {
  const _OrderScreen({required this.repository, required this.order});
  final SubscriptionRepository repository;
  final SubscriptionOrder order;
  @override
  State<_OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<_OrderScreen> {
  late SubscriptionOrder _order = widget.order;
  bool _busy = false, _checked = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (_busy || !widget.repository.active) return;
    setState(() {
      _busy = true;
      _checked = false;
      _error = null;
    });
    try {
      if (await widget.repository.usage() == null) {
        throw StateError('permission');
      }
      final value = await widget.repository.order(_order.id);
      if (mounted && widget.repository.active) {
        setState(() {
          _order = value;
          _checked = true;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = displayError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _launch() async {
    final uri = _order.paymentUrl;
    if (!_checked ||
        _busy ||
        !_order.payable ||
        !widget.repository.active ||
        uri == null) {
      return;
    }
    setState(() {
      _busy = true;
      _checked = false;
    });
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('launch');
      }
    } catch (_) {
      if (mounted) setState(() => _error = SubscriptionStrings.unavailable);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _copy(String label, String value) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: SelectableText(value),
      trailing: IconButton(
          tooltip: 'Sao chép $label',
          icon: const Icon(Icons.copy_outlined),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: value));
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text(AppStrings.donationCopied)));
            }
          }));
  @override
  Widget build(BuildContext context) {
    final transfer = _order.transfer;
    final payable =
        _checked && !_busy && _order.payable && widget.repository.active;
    return Scaffold(
        appBar: AppBar(title: const Text(SubscriptionStrings.payment)),
        body: SafeArea(
            child: ListView(
                padding: const EdgeInsets.all(AppSizes.medium),
                children: [
              if (_busy) const LinearProgressIndicator(),
              _Panel(children: [
                Text(_order.code,
                    style: Theme.of(context).textTheme.titleLarge),
                Text(_money(_order.amount, _order.currency)),
                Text(SubscriptionStrings.status(_order.state)),
                Text('Hạn thanh toán: ${_moment(_order.expiresAt)}'),
                const Text(SubscriptionStrings.paymentNote),
                if (_order.pending && !_order.payable)
                  const Text(SubscriptionStrings.expired),
                if (_error != null)
                  Text(_error!,
                      style: const TextStyle(color: AppColors.danger)),
                OutlinedButton(
                    onPressed: _busy ? null : _refresh,
                    child: const Text(SubscriptionStrings.check)),
              ]),
              if (payable && transfer != null)
                _Panel(children: [
                  if (transfer.environment == 'SANDBOX')
                    const Text(SubscriptionStrings.sandbox,
                        style: TextStyle(color: AppColors.goldText)),
                  if (transfer.qr != null && transfer.environment == 'LIVE')
                    Center(
                        child: SizedBox(
                            width: 220,
                            height: 220,
                            child: Image.network(transfer.qr.toString(),
                                errorBuilder: (_, __, ___) => const Text(
                                    SubscriptionStrings.unavailable)))),
                  _copy('Ngân hàng', transfer.bank),
                  _copy('Số tài khoản', transfer.account),
                  _copy('Chủ tài khoản', transfer.holder),
                  _copy('Số tiền', transfer.amount.toString()),
                  _copy('Nội dung chuyển khoản', transfer.content),
                ]),
              if (payable && transfer == null && _order.paymentUrl != null)
                FilledButton(
                    onPressed: _launch,
                    child: const Text(SubscriptionStrings.vnpay)),
              if (payable && transfer == null && _order.paymentUrl == null)
                const Text(SubscriptionStrings.unavailable),
            ])));
  }
}

import 'package:flutter/material.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../domain/models/finance_settlement.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../donations/widgets/donation_amount.dart';

typedef SettlementChoice = ({String action, int? id});

Future<SettlementChoice?> showFinanceSettlement(
        BuildContext context, Future<FinanceSettlementCheck> Function() load) =>
    showDialog<SettlementChoice>(
        context: context,
        builder: (_) => Dialog.fullscreen(child: _SettlementPanel(load: load)));

class _SettlementPanel extends StatefulWidget {
  const _SettlementPanel({required this.load});
  final Future<FinanceSettlementCheck> Function() load;

  @override
  State<_SettlementPanel> createState() => _SettlementPanelState();
}

class _SettlementPanelState extends State<_SettlementPanel> {
  late var _future = widget.load();

  void _reload() {
    setState(() {
      _future = widget.load();
    });
  }

  void _choose(String action, [int? id]) =>
      Navigator.pop(context, (action: action, id: id));

  Widget _section(String name, int count, {VoidCallback? open}) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        count == 0 ? Icons.check_circle_outline : Icons.pending_outlined,
        color: count == 0 ? AppColors.success : AppColors.goldText,
      ),
      title: Text(name),
      subtitle: Text(AppStrings.financePendingCount(count)),
      onTap: open,
      trailing: open == null ? null : const Icon(Icons.chevron_right));

  Widget _content(FinanceSettlementCheck value) =>
      ListView(padding: const EdgeInsets.all(AppSizes.medium), children: [
        Text(AppStrings.financeState(value.plan.state)),
        const Text(AppStrings.financeSettlementNotice),
        _section(AppStrings.financeOpenCampaigns, value.openCampaigns.length),
        for (final campaign in value.openCampaigns)
          OutlinedButton(
              onPressed: () => _choose('CAMPAIGN', campaign.id),
              child: Text(campaign.name ?? AppStrings.optionId(campaign.id))),
        _section(AppStrings.financePendingCashLabel, value.pendingCash.length,
            open: () => _choose('CASH')),
        _section(
            AppStrings.financePendingExpenses, value.pendingExpenses.length,
            open: () => _choose('EXPENSE')),
        _section(
            AppStrings.financePendingDonations, value.pendingDonations.length),
        for (final item in value.pendingDonations)
          OutlinedButton(
              onPressed: () => _choose('DONATION', item.id),
              child: Text(AppStrings.optionId(item.id))),
        _section(AppStrings.financePendingRefunds, value.pendingRefunds.length),
        for (final item in value.pendingRefunds)
          OutlinedButton(
              onPressed: () => _choose('DONATION', item.donationId),
              child: Text(AppStrings.optionId(item.request.id))),
        DonationAmount(
            label: AppStrings.donationReserved,
            amount: value.bankRefundReserved),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            value.eventEndReached
                ? Icons.check_circle_outline
                : Icons.schedule,
            color:
                value.eventEndReached ? AppColors.success : AppColors.goldText,
          ),
          title: Text(value.eventEndReached
              ? AppStrings.financeEventEndReached
              : AppStrings.financeEventEndPending),
        ),
        FilledButton(
            onPressed: value.plan.state == 'FUNDRAISING'
                ? (value.canClose ? () => _choose('CLOSE') : null)
                : (value.canSettle ? () => _choose('SETTLE') : null),
            child: Text(AppStrings.financeAction(
                value.plan.state == 'FUNDRAISING' ? 'CLOSE' : 'SETTLE'))),
        OutlinedButton(
            onPressed: _reload, child: const Text(AppStrings.donationCheck))
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: const Text(AppStrings.financeSettlementGuide),
          leading: IconButton(
              tooltip: AppStrings.cancel,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close))),
      body: SafeArea(
          child: FutureBuilder<FinanceSettlementCheck>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorRetryView(
                      message: displayError(snapshot.error!), onRetry: _reload);
                }
                return _content(snapshot.data!);
              })));
}

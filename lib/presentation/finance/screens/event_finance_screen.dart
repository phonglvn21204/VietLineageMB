import 'package:flutter/material.dart';
import '../widgets/finance_report_overview.dart';
import '../../../application/finance/event_finance_controller.dart';
import '../../../domain/models/event_finance.dart';
import '../../../domain/repositories/event_finance_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/app_section.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/heritage_hero.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../donations/widgets/donation_amount.dart';
import '../widgets/finance_totals.dart';
import '../widgets/finance_record_detail.dart';
import '../../../shared_ui/utils/date_formatter.dart';

enum _FinanceTab { plan, cash, expenses, report }

class EventFinanceScreen extends StatefulWidget {
  const EventFinanceScreen({
    super.key,
    required this.repository,
    this.embeddedTab,
    this.reportActions = const [],
  });
  final EventFinanceRepository repository;
  final int? embeddedTab;
  final List<Widget> reportActions;

  @override
  State<EventFinanceScreen> createState() => _EventFinanceScreenState();
}

class _EventFinanceScreenState extends State<EventFinanceScreen> {
  late final EventFinanceController controller;
  _FinanceTab _tab = _FinanceTab.plan;
  _FinanceTab get _activeTab => widget.embeddedTab == null
      ? _tab
      : _FinanceTab.values[widget.embeddedTab!];
  @override
  void initState() {
    super.initState();
    controller = EventFinanceController(widget.repository)..open();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  String _label(_FinanceTab tab) => switch (tab) {
        _FinanceTab.plan => AppStrings.financePlan,
        _FinanceTab.cash => AppStrings.financeMyCash,
        _FinanceTab.expenses => AppStrings.financeExpenses,
        _FinanceTab.report => AppStrings.financeReport,
      };

  Widget _plan(FinancePlan plan) => ListView(
        padding: const EdgeInsets.all(AppSizes.medium),
        children: [
          const HeritageHero(
            title: AppStrings.financeEvent,
            description: AppStrings.financePlan,
            illustrationLabel: AppStrings.templeIllustration,
            minHeight: AppSizes.compactHeroHeight,
          ),
          const SizedBox(height: AppSizes.gap),
          AppSection(title: plan.name, children: [
            Text(AppStrings.financeEnvironment(plan.environment)),
            Text(AppStrings.financeState(plan.state)),
            Text(plan.purpose),
            DonationAmount(
                label: AppStrings.financeBudget,
                amount: plan.budgetTotal,
                prominent: true),
          ]),
          for (final item in plan.items)
            Card(
                child: ListTile(
              title: Text(item.name),
              subtitle: Text([
                AppStrings.financeQuantity(item.quantity),
                donationMoney(item.unitCost),
                if (item.assigneeName != null) item.assigneeName!,
                AppStrings.financeWorkState(item.workState),
              ].join(' · ')),
              trailing: null,
              isThreeLine: false,
            )),
          OutlinedButton(
              onPressed: controller.open,
              child: const Text(AppStrings.donationCheck)),
        ],
      );

  Future<void> _detail(FinancePlan plan, int id, {required bool cash}) async {
    final reader = controller.reader;
    if (reader == null) return;
    await showFinanceRecord(context, reader, plan, id, cash: cash);
  }

  Widget _report(FinanceReport report) => ListView(
        padding: const EdgeInsets.all(AppSizes.medium),
        children: [
          const HeritageHero(
            title: AppStrings.financeEvent,
            description: AppStrings.financeReport,
            illustrationLabel: AppStrings.templeIllustration,
            minHeight: AppSizes.compactHeroHeight,
          ),
          const SizedBox(height: AppSizes.gap),
          AppSection(title: AppStrings.financeReport, children: [
            Text(AppStrings.financeEnvironment(report.environment)),
            Text(AppStrings.financeState(report.state)),
            if (report.state == 'SETTLED')
              const Text(AppStrings.financeSnapshot),
            if (DateFormatter.eventTime(report.reportedAt) != null)
              Text(DateFormatter.eventTime(report.reportedAt)!),
            FinanceReportOverview(report: report),
            DonationAmount(
                label: AppStrings.donationRefund,
                direction: MoneyDirection.expense,
                amount: report.totalRefunded),
            DonationAmount(
                label: AppStrings.financeReturned,
                direction: MoneyDirection.income,
                amount: report.totalReturned),
            DonationAmount(
                label: AppStrings.financeAvailable,
                direction: MoneyDirection.net,
                amount: report.available),
            const Text(AppStrings.donationNotBankBalance),
          ]),
          if (report.state != 'DRAFT')
            FinanceBudgetCoverageCard(report: report),
          if (widget.reportActions.isNotEmpty)
            AppSection(
                title: AppStrings.financeSettlementGuide,
                children: widget.reportActions),
          FinanceTotalsCard(title: AppStrings.financeBank, totals: report.bank),
          FinanceTotalsCard(title: AppStrings.financeCash, totals: report.cash),
          AppSection(title: AppStrings.financeBudgetComparison, children: [
            if (report.budgetItems == null)
              const Text(AppStrings.financeUnavailable)
            else if (report.budgetItems!.isEmpty)
              const Text(AppStrings.financeBookEmpty)
            else
              for (final item in report.budgetItems!)
                Card(
                    child: Padding(
                        padding: const EdgeInsets.all(AppSizes.medium),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(item.name),
                              Text(AppStrings.financeWorkState(item.workState)),
                              DonationAmount(
                                  label: AppStrings.financeBudget,
                                  amount: item.plannedAmount),
                              DonationAmount(
                                  label: AppStrings.financeSpent,
                                  direction: MoneyDirection.expense,
                                  amount: item.actualExpense),
                              DonationAmount(
                                  label: AppStrings.financeExpenseReserved,
                                  amount: item.reservedExpense),
                              DonationAmount(
                                  label: AppStrings.financeRemainingBudget,
                                  amount: item.remainingBudget),
                            ])))
          ]),
          OutlinedButton(
              onPressed: controller.open,
              child: const Text(AppStrings.donationCheck)),
        ],
      );

  Widget _content(FinancePlan plan, FinanceReport report) =>
      switch (_activeTab) {
        _FinanceTab.plan => _plan(plan),
        _FinanceTab.report => _report(report),
        _FinanceTab.cash => PagedList<FinanceCashReceipt>(
            controller: controller.cash,
            emptyText: AppStrings.financeNoCash,
            itemBuilder: (context, item) => Card(
                child: Padding(
              padding: const EdgeInsets.all(AppSizes.medium),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.receiptNumber),
                    Text(AppStrings.financeState(item.state)),
                    DonationAmount(
                        label: AppStrings.donationDeclared,
                        direction: item.state == 'CONFIRMED'
                            ? MoneyDirection.income
                            : MoneyDirection.neutral,
                        amount: item.amount),
                    DonationAmount(
                        label: AppStrings.donationRefund,
                        direction: MoneyDirection.expense,
                        amount: item.refundedAmount),
                    if (item.state == 'PENDING')
                      const Text(AppStrings.financePendingCash),
                    if (controller.reader != null)
                      OutlinedButton(
                          onPressed: () => _detail(plan, item.id, cash: true),
                          child: const Text(AppStrings.financeCashDetail)),
                  ]),
            )),
          ),
        _FinanceTab.expenses => PagedList<FinanceExpense>(
            controller: controller.expenses,
            emptyText: AppStrings.financeNoExpense,
            itemBuilder: (context, item) => Card(
                child: Padding(
              padding: const EdgeInsets.all(AppSizes.medium),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.description),
                    Text(AppStrings.financeState(item.state)),
                    Text(item.method == 'CASH'
                        ? AppStrings.financeCash
                        : AppStrings.financeBank),
                    DonationAmount(
                        label: AppStrings.donationAmountVnd,
                        direction: item.state == 'PAID'
                            ? MoneyDirection.expense
                            : MoneyDirection.neutral,
                        amount: item.amount),
                    DonationAmount(
                        label: AppStrings.financeReturned,
                        direction: MoneyDirection.income,
                        amount: item.returnedAmount),
                    if (item.state == 'APPROVED')
                      const Text(AppStrings.financeApprovedNotPaid),
                    if (controller.reader != null)
                      OutlinedButton(
                          onPressed: () => _detail(plan, item.id, cash: false),
                          child: const Text(AppStrings.financeExpenseDetail)),
                  ]),
            )),
          ),
      };

  @override
  Widget build(BuildContext context) {
    final content = ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.busy) return const LoadingView();
        if (controller.planUnavailable) {
          return ListView(
            padding: const EdgeInsets.all(AppSizes.medium),
            children: [
              const EmptyState(message: AppStrings.financePlanNotVisible),
              OutlinedButton(
                onPressed: controller.open,
                child: const Text(AppStrings.donationCheck),
              ),
            ],
          );
        }
        final plan = controller.plan;
        final report = controller.report;
        if (plan == null || report == null) {
          return ErrorRetryView(
            message: controller.error ?? AppStrings.financeUnavailable,
            onRetry: controller.open,
          );
        }
        return Column(
          children: [
            if (widget.embeddedTab == null)
              Padding(
                padding: const EdgeInsets.all(AppSizes.small),
                child: Wrap(
                  spacing: AppSizes.small,
                  children: [
                    for (final tab in _FinanceTab.values)
                      ChoiceChip(
                        label: Text(_label(tab)),
                        selected: _tab == tab,
                        onSelected: (_) => setState(() => _tab = tab),
                      ),
                  ],
                ),
              ),
            Expanded(child: _content(plan, report)),
          ],
        );
      },
    );
    if (widget.embeddedTab != null) return content;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.donationFinance)),
      body: SafeArea(child: content),
    );
  }
}

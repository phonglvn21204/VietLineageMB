import 'package:flutter/material.dart';
import '../../../application/common/paged_controller.dart';
import '../../../application/finance/finance_read_controller.dart';
import '../../../domain/models/event_finance.dart';
import '../../../domain/models/finance_read.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../donations/widgets/donation_amount.dart';
import 'finance_record_detail.dart';

Future<int?> showFinanceBooks(
        BuildContext context, FinanceReadController reader, FinancePlan plan) =>
    showDialog<int>(
        context: context,
        builder: (_) => Dialog.fullscreen(
            child: _FinanceBooks(reader: reader, plan: plan)));

class _FinanceBooks extends StatefulWidget {
  const _FinanceBooks({required this.reader, required this.plan});
  final FinanceReadController reader;
  final FinancePlan plan;

  @override
  State<_FinanceBooks> createState() => _FinanceBooksState();
}

class _FinanceBooksState extends State<_FinanceBooks> {
  late final _pages = {
    for (final kind in FinanceBookKind.values) kind: widget.reader.pages(kind)
  };
  FinanceBookKind _kind = FinanceBookKind.contributions;

  @override
  void initState() {
    super.initState();
    _pages[_kind]!.start();
  }

  @override
  void dispose() {
    for (final PagedController<FinanceBookRow> page in _pages.values) {
      page.dispose();
    }
    super.dispose();
  }

  String _label(FinanceBookKind kind) => switch (kind) {
        FinanceBookKind.contributions => AppStrings.financeContributionsBook,
        FinanceBookKind.entries => AppStrings.financeEntriesBook,
        FinanceBookKind.history => AppStrings.financeHistoryBook,
      };

  String? _bookTime(String? value) {
    if (_kind == FinanceBookKind.entries) {
      return DateFormatter.eventTime(value);
    }
    return DateFormatter.auditTime(value);
  }

  Widget _row(BuildContext context, FinanceBookRow row) => Card(
      child: Padding(
          padding: const EdgeInsets.all(AppSizes.medium),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(AppStrings.financeBookOperation(row.kind),
                style: Theme.of(context).textTheme.titleMedium),
            Text(AppStrings.optionId(row.id)),
            if (row.state != null) Text(AppStrings.financeState(row.state!)),
            if (row.method != null)
              Text(row.method == 'CASH'
                  ? AppStrings.financeCash
                  : AppStrings.financeBank),
            if (row.actor != null) Text(row.actor!),
            if (_bookTime(row.time) != null)
              Text(_bookTime(row.time)!),
            if (row.amount != null)
              DonationAmount(
                  label: _kind == FinanceBookKind.contributions
                      ? AppStrings.donationDeclared
                      : AppStrings.donationAmountVnd,
                  amount: row.amount),
            if (row.confirmed != null)
              DonationAmount(
                  label: AppStrings.donationReceived,
                  direction: MoneyDirection.income,
                  amount: row.confirmed),
            if (row.refunded != null)
              DonationAmount(
                  label: AppStrings.donationRefund,
                  direction: MoneyDirection.expense,
                  amount: row.refunded),
            if (row.reason != null) Text(row.reason!),
            if (row.reference != null) Text(row.reference!),
            if (row.resourceId != null)
              Text(AppStrings.optionId(row.resourceId!)),
            if (row.resultVersion != null)
              Text(AppStrings.financeVersion(row.resultVersion!)),
            if (row.proofId != null)
              Text(AppStrings.financeProofNumber(row.proofId!)),
            if (row.cashId != null || row.expenseId != null)
              OutlinedButton(
                  onPressed: () => showFinanceRecord(context, widget.reader,
                      widget.plan, row.cashId ?? row.expenseId!,
                      cash: row.cashId != null),
                  child: Text(row.cashId != null
                      ? AppStrings.financeCashDetail
                      : AppStrings.financeExpenseDetail)),
            if (row.donationId != null)
              OutlinedButton(
                  onPressed: () => Navigator.pop(context, row.donationId),
                  child: const Text(AppStrings.donationDetail)),
          ])));

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: const Text(AppStrings.financeBooks),
          leading: IconButton(
              tooltip: AppStrings.cancel,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close))),
      body: SafeArea(
          child: !widget.reader.active
              ? const EmptyState(message: AppStrings.sessionExpired)
              : Column(children: [
                  Wrap(spacing: AppSizes.small, children: [
                    for (final kind in FinanceBookKind.values)
                      ChoiceChip(
                          label: Text(_label(kind)),
                          selected: _kind == kind,
                          onSelected: (_) {
                            setState(() => _kind = kind);
                            _pages[kind]!.start();
                          }),
                  ]),
                  Expanded(
                      child: PagedList<FinanceBookRow>(
                          controller: _pages[_kind]!,
                          emptyText: AppStrings.financeBookEmpty,
                          itemBuilder: _row))
                ])));
}

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../application/finance/finance_read_controller.dart';
import '../../../domain/models/event_finance.dart';
import '../../../domain/models/finance_read.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../donations/widgets/donation_amount.dart';

typedef FinanceDetailAction = ({String action, FinanceRecordDetail record});

Future<FinanceDetailAction?> showFinanceRecord(BuildContext context,
        FinanceReadController reader, FinancePlan plan, int id,
        {required bool cash, bool manage = false}) =>
    showDialog<FinanceDetailAction>(
        context: context,
        builder: (_) => Dialog.fullscreen(
            child: _RecordView(
                reader: reader,
                plan: plan,
                id: id,
                cash: cash,
                manage: manage)));

class _RecordView extends StatefulWidget {
  const _RecordView(
      {required this.reader,
      required this.plan,
      required this.id,
      required this.cash,
      required this.manage});
  final FinanceReadController reader;
  final FinancePlan plan;
  final int id;
  final bool cash, manage;

  @override
  State<_RecordView> createState() => _RecordViewState();
}

class _RecordViewState extends State<_RecordView> {
  late var _future = widget.reader.record(widget.id, cash: widget.cash);

  void _reload() {
    setState(() {
      _future = widget.reader.record(widget.id, cash: widget.cash);
    });
  }

  bool _downloading = false;
  String? _error;

  Future<void> _proof(int id) async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _error = null;
    });
    try {
      final file = await widget.reader.download(id);
      if (!mounted || !widget.reader.active || !file.fresh) return;
      if (!await launchUrl(file.url, mode: LaunchMode.externalApplication)) {
        if (mounted) {
          setState(() => _error = AppStrings.mediaStorageUnavailable);
        }
      }
    } catch (cause) {
      if (mounted) setState(() => _error = displayError(cause));
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Widget _field(String title, String value) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(value));

  Widget _time(String label, String? value) =>
      _field(label, DateFormatter.eventTime(value) ?? AppStrings.unknownStatus);

  Widget _details(FinanceRecordDetail record) {
    final cash = record.cash;
    final expense = record.expense;
    String? budgetName;
    if (expense != null) {
      for (final item in widget.plan.items) {
        if (item.id == expense.budgetItemId) budgetName = item.name;
      }
    }
    return ListView(padding: const EdgeInsets.all(AppSizes.medium), children: [
      Text(AppStrings.optionId(record.id)),
      Text(AppStrings.financeState(record.state),
          style: Theme.of(context).textTheme.titleLarge),
      DonationAmount(
          label: AppStrings.donationAmountVnd,
          direction: cash?.state == 'CONFIRMED'
              ? MoneyDirection.income
              : expense?.state == 'PAID'
                  ? MoneyDirection.expense
                  : MoneyDirection.neutral,
          amount: cash?.amount ?? expense?.amount),
      DonationAmount(
          label: cash != null
              ? AppStrings.donationRefund
              : AppStrings.financeReturned,
          direction: cash != null
              ? MoneyDirection.expense
              : MoneyDirection.income,
          amount: cash?.refundedAmount ?? expense?.returnedAmount),
      if (cash != null) ...[
        _field(AppStrings.financeReceiptNumber, cash.receiptNumber),
        _field(AppStrings.financeMethod, AppStrings.financeCash),
        _field(AppStrings.financeDonor,
            cash.donorName ?? AppStrings.optionId(cash.donorId)),
        if (record.collector != null)
          _field(AppStrings.financeCollector, record.collector!),
        if (record.recorder != null)
          _field(AppStrings.financeRecorder, record.recorder!),
        if (record.confirmedBy != null)
          _field(AppStrings.financeConfirmedBy,
              AppStrings.optionId(record.confirmedBy!)),
        _time(AppStrings.financeReceivedAt, cash.receivedAt),
        if (record.confirmedAt != null)
          _time(AppStrings.financeConfirmedAt, record.confirmedAt),
        if (record.note != null)
          _field(AppStrings.financeDescription, record.note!),
      ],
      if (expense != null) ...[
        _field(AppStrings.financeDescription, expense.description),
        _field(AppStrings.financeItemName,
            budgetName ?? AppStrings.optionId(expense.budgetItemId)),
        _field(
            AppStrings.financeMethod,
            expense.method == 'CASH'
                ? AppStrings.financeCash
                : AppStrings.financeBank),
        if (expense.payee != null)
          _field(AppStrings.financePayee, expense.payee!),
        if (record.approvedAt != null)
          _time(AppStrings.financeApprovedAt, record.approvedAt),
        if (record.paidAt != null)
          _time(AppStrings.financePaidAt, record.paidAt),
        if (widget.manage && record.createdBy != null)
          _field(AppStrings.financeRecorder,
              AppStrings.optionId(record.createdBy!)),
        if (widget.manage && record.approvedBy != null)
          _field(AppStrings.financeApprovedBy,
              AppStrings.optionId(record.approvedBy!)),
        if (widget.manage && record.paidBy != null)
          _field(AppStrings.financePaidBy, AppStrings.optionId(record.paidBy!)),
        if (record.reference != null)
          _field(AppStrings.proofBankReference, record.reference!),
      ],
      if (record.reason != null)
        _field(AppStrings.bankReviewReason, record.reason!),
      if (_error != null) Text(_error!),
      if (_downloading) const LoadingView(),
      for (final proofId in record.proofIds)
        OutlinedButton(
            onPressed: _downloading ? null : () => _proof(proofId),
            child: Text(AppStrings.financeProofNumber(proofId))),
      if (widget.manage)
        for (final action in record.actions(widget.plan.state))
          OutlinedButton(
              onPressed: _downloading
                  ? null
                  : () =>
                      Navigator.pop(context, (action: action, record: record)),
              child: Text(action == 'EDIT'
                  ? AppStrings.financeEditExpense
                  : AppStrings.financeAction(action))),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: Text(widget.cash
              ? AppStrings.financeCashDetail
              : AppStrings.financeExpenseDetail),
          leading: IconButton(
              tooltip: AppStrings.cancel,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close))),
      body: SafeArea(
          child: FutureBuilder<FinanceRecordDetail>(
              future: _future,
              builder: (context, snapshot) {
                if (!widget.reader.active) {
                  return const EmptyState(message: AppStrings.sessionExpired);
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorRetryView(
                      message: displayError(snapshot.error!), onRetry: _reload);
                }
                return _details(snapshot.data!);
              })));
}

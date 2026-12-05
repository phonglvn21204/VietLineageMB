import 'package:flutter/material.dart';
import '../../../application/finance/finance_management_controller.dart';
import '../../../application/events/event_calendar.dart';
import '../../../domain/models/event_finance.dart';
import '../../../domain/models/finance_management.dart';
import '../../../domain/repositories/event_feature_repository.dart';
import '../../../domain/repositories/finance_management_repository.dart';
import '../../../domain/models/private_photo.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../donations/widgets/donation_amount.dart';
import '../widgets/finance_plan_dialog.dart';
import '../widgets/finance_command_dialog.dart';

class FinanceManagementScreen extends StatefulWidget {
  const FinanceManagementScreen(
      {super.key,
      required this.clanId,
      required this.eventId,
      required this.events,
      required this.repository});
  final int clanId, eventId;
  final EventFeatureRepository events;
  final FinanceManagementRepository repository;
  @override
  State<FinanceManagementScreen> createState() =>
      _FinanceManagementScreenState();
}

class _FinanceManagementScreenState extends State<FinanceManagementScreen> {
  late final controller = FinanceManagementController(
      widget.clanId, widget.eventId, widget.events, widget.repository);
  int _tab = 0;
  @override
  void initState() {
    super.initState();
    controller.open();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _plan() async {
    final original = controller.plan;
    final draft = await showDialog<FinancePlanDraft>(
        context: context,
        builder: (_) =>
            FinancePlanDialog(plan: original, accounts: controller.accounts));
    if (!mounted || draft == null || !identical(original, controller.plan)) {
      return;
    }
    await controller.submit(FinanceCommand.plan(draft, original));
  }

  Future<Map<String, dynamic>?> _form(String title, List<FinanceField> fields,
          {Future<int> Function(PrivatePhoto)? upload}) =>
      showDialog<Map<String, dynamic>>(
          context: context,
          builder: (_) => FinanceCommandDialog(
              title: title, fields: fields, upload: upload));
  Future<void> _action(
      String path, String type, int id, int version, String action,
      {String? purpose, int? maxAmount}) async {
    final result = await _form(
        AppStrings.financeAction(action),
        [
          const FinanceField('reason', AppStrings.bankReviewReason, max: 2000),
          if (maxAmount != null)
            FinanceField('amount', AppStrings.donationAmountVnd,
                value: '$maxAmount', number: true, max: 12),
          if (purpose != null && action != 'CONFIRM') ...[
            const FinanceField('reference', AppStrings.proofBankReference,
                max: 128),
            FinanceField('occurredAt', AppStrings.financeTime,
                value: EventCalendar.wire(EventCalendar.vietnamNow()), max: 19),
          ],
        ],
        upload: purpose == null
            ? null
            : (photo) => controller.upload(id, version, purpose, photo));
    if (!mounted || result == null) return;
    if (maxAmount != null && (result['amount'] as int) > maxAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.financeInvalid)));
      return;
    }
    await controller.submit(FinanceCommand.action(
        path, type, id, version, action, result['reason'] as String,
        amount: result['amount'] as int?,
        proofId: result['proofId'] as int?,
        reference: result['reference'] as String?,
        occurredAt: result['occurredAt'] as String?));
  }

  Future<void> _cash() async {
    final plan = controller.plan!;
    final accounts = {for (final a in controller.accounts) '${a.id}': a.name};
    final body = await _form(AppStrings.financeCreateCash, [
      FinanceField('donorId', AppStrings.financeDonor,
          number: true, options: accounts),
      FinanceField('collectedById', AppStrings.financeCollector,
          number: true, options: accounts),
      const FinanceField('receiptNumber', AppStrings.financeReceiptNumber,
          max: 128),
      const FinanceField('amount', AppStrings.donationAmountVnd,
          number: true, max: 12),
      FinanceField('receivedAt', AppStrings.financeTime,
          value: EventCalendar.wire(EventCalendar.vietnamNow()), max: 19),
      const FinanceField('note', AppStrings.financeDescription, max: 2000),
    ]);
    if (!mounted || body == null || !identical(plan, controller.plan)) return;
    await controller.submit(FinanceCommand('/cash-contributions', 'POST',
        {'expectedVersion': plan.version, ...body}, 'CASH_CONTRIBUTION'));
  }

  Future<void> _expense([FinanceExpense? original]) async {
    final plan = controller.plan!;
    final body = await _form(
        original == null
            ? AppStrings.financeCreateExpense
            : AppStrings.financeEditExpense,
        [
          FinanceField('budgetItemId', AppStrings.financeItemName,
              number: true,
              value: original == null ? '' : '${original.budgetItemId}',
              options: {for (final i in plan.items) '${i.id}': i.name}),
          FinanceField('description', AppStrings.financeDescription,
              value: original?.description ?? '', max: 2000),
          FinanceField('payee', AppStrings.financePayee,
              value: original?.payee ?? ''),
          FinanceField('method', AppStrings.financeCash,
              value: original?.method ?? 'CASH',
              options: const {
                'CASH': AppStrings.financeCash,
                'BANK_TRANSFER': AppStrings.financeBank
              }),
          FinanceField('amount', AppStrings.donationAmountVnd,
              value: original == null ? '' : '${original.amount}',
              number: true,
              max: 12),
        ]);
    if (!mounted || body == null || !identical(plan, controller.plan)) return;
    await controller.submit(FinanceCommand(
        original == null ? '/expenses' : '/expenses/${original.id}',
        original == null ? 'POST' : 'PUT',
        {'expectedVersion': original?.version ?? plan.version, ...body},
        'EXPENSE',
        id: original?.id));
  }

  Widget _button(String action, VoidCallback run) => OutlinedButton(
      onPressed: controller.canWrite ? run : null,
      child: Text(AppStrings.financeAction(action)));
  Widget _planView(FinancePlan plan) =>
      ListView(padding: const EdgeInsets.all(AppSizes.medium), children: [
        Text(plan.name, style: Theme.of(context).textTheme.titleLarge),
        Text(plan.purpose),
        Text(AppStrings.financeEnvironment(plan.environment)),
        Text(AppStrings.financeState(plan.state)),
        DonationAmount(
            label: AppStrings.financeBudget, amount: plan.budgetTotal),
        for (final item in plan.items)
          Card(
              child: ListTile(
                  title: Text(item.name),
                  subtitle: Text(AppStrings.financeQuantity(item.quantity)),
                  trailing: Text(donationMoney(item.plannedAmount)))),
        if (plan.state == 'DRAFT') ...[
          OutlinedButton(
              onPressed: controller.canWrite ? _plan : null,
              child: const Text(AppStrings.financeEditPlan)),
          _button('APPROVE',
              () => _action('/plan', 'PLAN', plan.id, plan.version, 'APPROVE')),
        ],
        if (plan.state == 'APPROVED' && controller.event?.status == 'PUBLISHED')
          _button('OPEN',
              () => _action('/plan', 'PLAN', plan.id, plan.version, 'OPEN')),
        if (plan.state == 'FUNDRAISING')
          _button('CLOSE',
              () => _action('/plan', 'PLAN', plan.id, plan.version, 'CLOSE')),
        if (plan.state == 'CLOSED')
          _button('SETTLE',
              () => _action('/plan', 'PLAN', plan.id, plan.version, 'SETTLE')),
      ]);
  Widget _cashView(FinancePlan plan) => Column(children: [
        if (plan.state == 'FUNDRAISING')
          FilledButton(
              onPressed: controller.canWrite && controller.accounts.isNotEmpty
                  ? _cash
                  : null,
              child: const Text(AppStrings.financeCreateCash)),
        Expanded(
            child: PagedList<FinanceCashReceipt>(
                controller: controller.cash,
                emptyText: AppStrings.financeNoCash,
                itemBuilder: (_, item) => Card(
                    child: Padding(
                        padding: const EdgeInsets.all(AppSizes.medium),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.receiptNumber),
                              Text(item.donorName ??
                                  AppStrings.optionId(item.donorId)),
                              Text(AppStrings.financeState(item.state)),
                              DonationAmount(
                                  label: AppStrings.donationAmountVnd,
                                  amount: item.amount),
                              DonationAmount(
                                  label: AppStrings.donationRefund,
                                  amount: item.refundedAmount),
                              Wrap(spacing: AppSizes.small, children: [
                                if (item.state == 'PENDING') ...[
                                  if (const {'FUNDRAISING', 'CLOSED'}
                                      .contains(plan.state))
                                    _button(
                                        'CONFIRM',
                                        () => _action(
                                            '/cash-contributions/${item.id}',
                                            'CASH_CONTRIBUTION',
                                            item.id,
                                            item.version,
                                            'CONFIRM',
                                            purpose: 'CASH_RECEIPT')),
                                  _button(
                                      'REJECT',
                                      () => _action(
                                          '/cash-contributions/${item.id}',
                                          'CASH_CONTRIBUTION',
                                          item.id,
                                          item.version,
                                          'REJECT')),
                                ],
                                if (item.state == 'CONFIRMED' &&
                                    item.amount > item.refundedAmount)
                                  _button(
                                      'REFUND',
                                      () => _action(
                                          '/cash-contributions/${item.id}',
                                          'CASH_CONTRIBUTION',
                                          item.id,
                                          item.version,
                                          'REFUND',
                                          purpose: 'CASH_REFUND',
                                          maxAmount: item.amount -
                                              item.refundedAmount)),
                              ]),
                            ]))))),
      ]);
  Widget _expensesView(FinancePlan plan) => Column(children: [
        if (const {'FUNDRAISING', 'CLOSED'}.contains(plan.state))
          FilledButton(
              onPressed: controller.canWrite && plan.items.isNotEmpty
                  ? () => _expense()
                  : null,
              child: const Text(AppStrings.financeCreateExpense)),
        Expanded(
            child: PagedList<FinanceExpense>(
                controller: controller.expenses,
                emptyText: AppStrings.financeNoExpense,
                itemBuilder: (_, item) => Card(
                    child: Padding(
                        padding: const EdgeInsets.all(AppSizes.medium),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.description),
                              if (item.payee != null) Text(item.payee!),
                              Text(AppStrings.financeState(item.state)),
                              DonationAmount(
                                  label: AppStrings.donationAmountVnd,
                                  amount: item.amount),
                              DonationAmount(
                                  label: AppStrings.financeReturned,
                                  amount: item.returnedAmount),
                              Wrap(spacing: AppSizes.small, children: [
                                if (const {'DRAFT', 'REJECTED'}
                                    .contains(item.state))
                                  OutlinedButton(
                                      onPressed: controller.canWrite
                                          ? () => _expense(item)
                                          : null,
                                      child: const Text(
                                          AppStrings.financeEditExpense)),
                                for (final action in switch (item.state) {
                                  'DRAFT' => ['SUBMIT', 'CANCEL'],
                                  'SUBMITTED' => [
                                      'APPROVE',
                                      'REJECT',
                                      'CANCEL'
                                    ],
                                  'APPROVED' => ['CANCEL', 'RECORD_PAYMENT'],
                                  'REJECTED' => ['CANCEL'],
                                  'PAID' => item.amount > item.returnedAmount
                                      ? ['RECORD_RETURN']
                                      : [],
                                  _ => <String>[]
                                })
                                  _button(
                                      action,
                                      () => _action(
                                          '/expenses/${item.id}',
                                          'EXPENSE',
                                          item.id,
                                          item.version,
                                          action,
                                          purpose: action == 'RECORD_PAYMENT'
                                              ? 'EXPENSE_PAYMENT'
                                              : action == 'RECORD_RETURN'
                                                  ? 'EXPENSE_RETURN'
                                                  : null,
                                          maxAmount: action == 'RECORD_RETURN'
                                              ? item.amount -
                                                  item.returnedAmount
                                              : null)),
                              ]),
                            ]))))),
      ]);
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text(AppStrings.financeManage)),
      body: SafeArea(
          child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                if (controller.busy) return const LoadingView();
                if (controller.uncertain) {
                  return Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(controller.error ?? AppStrings.donationUncertain),
                    FilledButton(
                        onPressed: controller.retry,
                        child: const Text(AppStrings.financeRetryIntent))
                  ]));
                }
                if (controller.error != null || !controller.owner) {
                  return ErrorRetryView(
                      message: controller.error ?? AppStrings.forbidden,
                      onRetry: controller.open);
                }
                final plan = controller.plan;
                if (plan == null) {
                  return Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text(AppStrings.financePlanNotVisible),
                    if (controller.missing &&
                        controller.event?.status != 'CANCELLED')
                      FilledButton(
                          onPressed: controller.canWrite ? _plan : null,
                          child: const Text(AppStrings.financeCreatePlan)),
                  ]));
                }
                return Column(children: [
                  Wrap(spacing: AppSizes.small, children: [
                    for (final entry in [
                      AppStrings.financePlan,
                      AppStrings.financeOwnerCash,
                      AppStrings.financeExpenses
                    ].indexed)
                      ChoiceChip(
                          label: Text(entry.$2),
                          selected: _tab == entry.$1,
                          onSelected: (_) => setState(() => _tab = entry.$1))
                  ]),
                  Expanded(
                      child: switch (_tab) {
                    1 => _cashView(plan),
                    2 => _expensesView(plan),
                    _ => _planView(plan)
                  }),
                  TextButton(
                      onPressed: controller.open,
                      child: const Text(AppStrings.donationCheck)),
                ]);
              })));
}

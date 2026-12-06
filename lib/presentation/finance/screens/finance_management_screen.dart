import 'package:flutter/material.dart';
import '../../../shared_ui/widgets/app_section.dart';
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
import '../widgets/finance_record_detail.dart';
import '../widgets/finance_books.dart';
import '../widgets/finance_settlement_panel.dart';
import '../../../domain/repositories/event_finance_repository.dart';
import 'event_finance_screen.dart';
import '../../../domain/repositories/donation_repository.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';

class FinanceManagementScreen extends StatefulWidget {
  const FinanceManagementScreen(
      {super.key,
      required this.clanId,
      required this.eventId,
      required this.events,
      required this.repository,
      this.donations,
      this.reportRepository,
      this.embeddedTab,
      this.onTabChanged});
  final int clanId, eventId;
  final EventFeatureRepository events;
  final FinanceManagementRepository repository;
  final DonationRepository? donations;
  final EventFinanceRepository? reportRepository;
  final int? embeddedTab;
  final ValueChanged<int>? onTabChanged;
  @override
  State<FinanceManagementScreen> createState() =>
      _FinanceManagementScreenState();
}

class _FinanceManagementScreenState extends State<FinanceManagementScreen> {
  late final controller = FinanceManagementController(
      widget.clanId, widget.eventId, widget.events, widget.repository,
      donations: widget.donations);
  int _tab = 0;
  int get _activeTab => widget.embeddedTab ?? _tab;

  void _selectTab(int tab) {
    if (widget.embeddedTab != null) {
      widget.onTabChanged?.call(tab);
    } else {
      setState(() => _tab = tab);
    }
  }

  String _settlementReason = '';
  final _progressDrafts = <int, String>{};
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

  Future<void> _reviseBudget(FinancePlan plan) async {
    final draft = await showDialog<FinancePlanDraft>(
        context: context,
        builder: (_) => FinancePlanDialog(
            plan: plan, accounts: controller.accounts, revision: true));
    if (!mounted || draft == null || !identical(plan, controller.plan)) return;
    final result = await _form(AppStrings.financeReviseBudget, [
      const FinanceField('reason', AppStrings.bankReviewReason, max: 2000),
    ]);
    if (!mounted || result == null || !identical(plan, controller.plan)) return;
    await controller.submit(
        FinanceCommand.reviseBudget(plan, draft, result['reason'] as String));
  }

  Future<void> _collectionDeadline(FinancePlan plan,
      {bool clear = false}) async {
    final result = await _form(
        clear
            ? AppStrings.financeClearDeadline
            : AppStrings.financeCollectionDeadline,
        [
          if (!clear)
            FinanceField('closesAt', AppStrings.financeDeadlineFormat,
                value: plan.collectionClosesAt ?? '', max: 19),
          const FinanceField('reason', AppStrings.bankReviewReason, max: 2000),
        ]);
    if (!mounted || result == null || !identical(plan, controller.plan)) return;
    await controller.submit(FinanceCommand.collectionDeadline(
        plan,
        clear ? null : result['closesAt'] as String,
        result['reason'] as String));
  }

  Future<Map<String, dynamic>?> _form(String title, List<FinanceField> fields,
          {Future<int> Function(PrivatePhoto, {required bool restart})?
              upload}) =>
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
          FinanceField('reason', AppStrings.bankReviewReason,
              max: 2000,
              value: action == 'CLOSE' || action == 'SETTLE'
                  ? _settlementReason
                  : ''),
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
            : (photo, {required restart}) => controller
                .upload(id, version, purpose, photo, restart: restart));
    if (!mounted || result == null) return;
    if (maxAmount != null && (result['amount'] as int) > maxAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.financeInvalid)));
      return;
    }
    if (action == 'CLOSE' || action == 'SETTLE') {
      _settlementReason = result['reason'] as String;
    }
    await controller.submit(FinanceCommand.action(
        path, type, id, version, action, result['reason'] as String,
        amount: result['amount'] as int?,
        proofId: result['proofId'] as int?,
        reference: result['reference'] as String?,
        occurredAt: result['occurredAt'] as String?));
    if (mounted &&
        (action == 'CLOSE' || action == 'SETTLE') &&
        controller.error == null &&
        !controller.uncertain) {
      _settlementReason = '';
    }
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

  Future<void> _detail(FinancePlan plan, int id, {required bool cash}) async {
    final reader = controller.reader;
    if (reader == null) return;
    final selected = await showFinanceRecord(context, reader, plan, id,
        cash: cash, manage: controller.canWrite);
    if (!mounted ||
        selected == null ||
        !identical(plan, controller.plan) ||
        !controller.canWrite) {
      return;
    }
    final record = selected.record;
    final action = selected.action;
    if (action == 'EDIT') {
      await _expense(record.expense);
      return;
    }
    final purpose = switch (action) {
      'CONFIRM' => 'CASH_RECEIPT',
      'REFUND' => 'CASH_REFUND',
      'RECORD_PAYMENT' => 'EXPENSE_PAYMENT',
      'RECORD_RETURN' => 'EXPENSE_RETURN',
      _ => null,
    };
    final maxAmount = action == 'REFUND'
        ? record.cash!.amount - record.cash!.refundedAmount
        : action == 'RECORD_RETURN'
            ? record.expense!.amount - record.expense!.returnedAmount
            : null;
    await _action(cash ? '/cash-contributions/$id' : '/expenses/$id',
        cash ? 'CASH_CONTRIBUTION' : 'EXPENSE', id, record.version, action,
        purpose: purpose, maxAmount: maxAmount);
  }

  Future<void> _books(FinancePlan plan) async {
    final reader = controller.reader;
    if (reader == null) return;
    final donationId = await showFinanceBooks(context, reader, plan);
    if (mounted && donationId != null && controller.active) {
      await context
          .push<void>(AppRoutes.donationDetail(widget.clanId, donationId));
      if (mounted && controller.active) await controller.open();
    }
  }

  Future<void> _settlement(FinancePlan plan) async {
    final result = await showFinanceSettlement(context, controller.settlement);
    if (!mounted ||
        result == null ||
        !identical(plan, controller.plan) ||
        !controller.active) {
      return;
    }
    switch (result.action) {
      case 'CLOSE':
      case 'SETTLE':
        await _action('/plan', 'PLAN', plan.id, plan.version, result.action);
      case 'CASH':
        _selectTab(1);
      case 'EXPENSE':
        _selectTab(2);
      case 'CAMPAIGN':
        await context
            .push<void>(AppRoutes.donationCampaign(widget.clanId, result.id!));
        if (mounted && controller.active) await controller.open();
      case 'DONATION':
        await context.push<void>(
            AppRoutes.donationOperations(widget.clanId, result.id!));
        if (mounted && controller.active) await controller.open();
    }
  }

  Future<void> _progress(FinancePlan plan, FinanceBudgetItem item) async {
    if (!controller.canWrite) return;
    var selected = _progressDrafts[item.id] ?? item.workState;
    final result = await showDialog<String>(
        context: context,
        builder: (context) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
                  title: const Text(AppStrings.financeProgress),
                  content: SingleChildScrollView(
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        Text(item.name),
                        Text(AppStrings.financeWorkState(item.workState)),
                        for (final state in ['TODO', 'IN_PROGRESS', 'DONE'])
                          RadioListTile<String>(
                              value: state,
                              groupValue: selected,
                              title: Text(AppStrings.financeWorkState(state)),
                              onChanged: (value) =>
                                  update(() => selected = value!))
                      ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(AppStrings.cancel)),
                    FilledButton(
                        onPressed: selected == item.workState
                            ? null
                            : () => Navigator.pop(context, selected),
                        child: const Text(AppStrings.financeConfirm))
                  ],
                )));
    if (!mounted || result == null || !identical(plan, controller.plan)) {
      return;
    }
    _progressDrafts[item.id] = result;
    await controller.submit(FinanceCommand.progress(item, result));
    if (mounted && controller.error == null && !controller.uncertain) {
      _progressDrafts.remove(item.id);
    }
  }

  Widget _button(String action, VoidCallback run) => OutlinedButton(
      onPressed: controller.canWrite ? run : null,
      child: Text(AppStrings.financeAction(action)));
  Widget _planView(FinancePlan plan) =>
      ListView(padding: const EdgeInsets.all(AppSizes.medium), children: [
        AppSection(title: plan.name, children: [
          Text(plan.purpose),
          Text(AppStrings.financeEnvironment(plan.environment)),
          Text(AppStrings.financeState(plan.state)),
          const SizedBox(height: AppSizes.gap),
          DonationAmount(
              label: AppStrings.financeBudget,
              amount: plan.budgetTotal,
              prominent: true,
              dark: true),
        ]),
        for (final item in plan.items)
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(AppSizes.medium),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(item.name),
                        Text(AppStrings.financeQuantity(item.quantity)),
                        Text(donationMoney(item.plannedAmount)),
                        if (item.assigneeName != null) Text(item.assigneeName!),
                        Text(AppStrings.financeWorkState(item.workState)),
                        if (plan.state != 'SETTLED')
                          OutlinedButton(
                              onPressed: controller.canWrite
                                  ? () => _progress(plan, item)
                                  : null,
                              child: const Text(AppStrings.financeProgress))
                      ]))),
        if (controller.reader != null)
          OutlinedButton(
              onPressed: () => _books(plan),
              child: const Text(AppStrings.financeBooks)),
        Text(plan.collectionClosesAt ?? AppStrings.financeDeadlineUnset),
        if (const {'DRAFT', 'APPROVED', 'FUNDRAISING'}.contains(plan.state) &&
            controller.event?.status != 'CANCELLED') ...[
          OutlinedButton(
              onPressed:
                  controller.canWrite ? () => _collectionDeadline(plan) : null,
              child: const Text(AppStrings.financeCollectionDeadline)),
          if (plan.collectionClosesAt != null)
            OutlinedButton(
                onPressed: controller.canWrite
                    ? () => _collectionDeadline(plan, clear: true)
                    : null,
                child: const Text(AppStrings.financeClearDeadline)),
        ],
        if (const {'APPROVED', 'FUNDRAISING', 'CLOSED'}.contains(plan.state) &&
            controller.event?.status != 'CANCELLED')
          OutlinedButton(
              onPressed: controller.canWrite ? () => _reviseBudget(plan) : null,
              child: const Text(AppStrings.financeReviseBudget)),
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
        if (const {'FUNDRAISING', 'CLOSED'}.contains(plan.state))
          OutlinedButton(
              onPressed: controller.canWrite ? () => _settlement(plan) : null,
              child: const Text(AppStrings.financeSettlementGuide)),
      ]);
  Widget _cashView(FinancePlan plan) => Column(children: [
        Expanded(
            child: PagedList<FinanceCashReceipt>(
                controller: controller.cash,
                header: AppSection(
                  title: AppStrings.financeOwnerCash,
                  children: [
                    Text(AppStrings.financeState(plan.state)),
                    const Text(AppStrings.financeCashGuide),
                    if (plan.state == 'FUNDRAISING')
                      FilledButton(
                        onPressed: controller.canWrite &&
                                controller.accounts.isNotEmpty
                            ? _cash
                            : null,
                        child: const Text(AppStrings.financeCreateCash),
                      ),
                  ],
                ),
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
                                  direction: item.state == 'CONFIRMED'
                                      ? MoneyDirection.income
                                      : MoneyDirection.neutral,
                                  amount: item.amount),
                              DonationAmount(
                                  label: AppStrings.donationRefund,
                                  direction: MoneyDirection.expense,
                                  amount: item.refundedAmount),
                              if (controller.reader != null)
                                OutlinedButton(
                                    onPressed: () =>
                                        _detail(plan, item.id, cash: true),
                                    child: const Text(
                                        AppStrings.financeCashDetail)),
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
        Expanded(
            child: PagedList<FinanceExpense>(
                controller: controller.expenses,
                header: AppSection(
                  title: AppStrings.financeExpenses,
                  children: [
                    Text(AppStrings.financeState(plan.state)),
                    const Text(AppStrings.financeRecordedOnly),
                    if (const {'FUNDRAISING', 'CLOSED'}.contains(plan.state))
                      FilledButton(
                        onPressed:
                            controller.canWrite && plan.items.isNotEmpty
                                ? () => _expense()
                                : null,
                        child: const Text(AppStrings.financeCreateExpense),
                      ),
                  ],
                ),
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
                                  direction: item.state == 'PAID'
                                      ? MoneyDirection.expense
                                      : MoneyDirection.neutral,
                                  amount: item.amount),
                              DonationAmount(
                                  label: AppStrings.financeReturned,
                                  direction: MoneyDirection.income,
                                  amount: item.returnedAmount),
                              if (controller.reader != null)
                                OutlinedButton(
                                    onPressed: () =>
                                        _detail(plan, item.id, cash: false),
                                    child: const Text(
                                        AppStrings.financeExpenseDetail)),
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
  Widget _reportView(FinancePlan plan) {
    final repository = widget.reportRepository;
    if (repository == null) return _planView(plan);
    return EventFinanceScreen(
      repository: repository,
      embeddedTab: 3,
      reportActions: [
        if (const {'FUNDRAISING', 'CLOSED'}.contains(plan.state))
          OutlinedButton(
              onPressed: controller.canWrite ? () => _settlement(plan) : null,
              child: const Text(AppStrings.financeSettlementGuide)),
        if (controller.reader != null)
          OutlinedButton(
              onPressed: () => _books(plan),
              child: const Text(AppStrings.financeBooks)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.busy) return const LoadingView();
        if (controller.uncertain) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(controller.error ?? AppStrings.donationUncertain),
                FilledButton(
                  onPressed: controller.retry,
                  child: const Text(AppStrings.financeRetryIntent),
                ),
              ],
            ),
          );
        }
        if (controller.error != null || !controller.owner) {
          return ErrorRetryView(
            message: controller.error ?? AppStrings.forbidden,
            onRetry: controller.open,
          );
        }
        final plan = controller.plan;
        if (plan == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(AppStrings.financePlanNotVisible),
                if (controller.missing &&
                    controller.event?.status != 'CANCELLED')
                  FilledButton(
                    onPressed: !controller.canWrite
                        ? null
                        : _activeTab == 0
                            ? _plan
                            : () => _selectTab(0),
                    child: Text(_activeTab == 0
                        ? AppStrings.financeCreatePlan
                        : AppStrings.financePlan),
                  ),
              ],
            ),
          );
        }
        return Column(
          children: [
            if (widget.embeddedTab == null)
              Wrap(
                spacing: AppSizes.small,
                children: [
                  for (final entry in [
                    AppStrings.financePlan,
                    AppStrings.financeOwnerCash,
                    AppStrings.financeExpenses,
                  ].indexed)
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: _activeTab == entry.$1,
                      onSelected: (_) => _selectTab(entry.$1),
                    ),
                ],
              ),
            Expanded(
              child: switch (_activeTab) {
                1 => _cashView(plan),
                2 => _expensesView(plan),
                3 => _reportView(plan),
                _ => _planView(plan),
              },
            ),
            TextButton(
              onPressed: controller.open,
              child: const Text(AppStrings.donationCheck),
            ),
          ],
        );
      },
    );
    if (widget.embeddedTab != null) return content;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.financeManage)),
      body: SafeArea(child: content),
    );
  }
}

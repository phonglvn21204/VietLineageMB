import 'package:flutter/material.dart';
import '../../donations/widgets/donation_amount.dart';
import '../../../domain/models/event_finance.dart';
import '../../../domain/models/event_options.dart';
import '../../../domain/models/finance_management.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_sizes.dart';

class FinancePlanDialog extends StatefulWidget {
  const FinancePlanDialog(
      {super.key, this.plan, required this.accounts, this.revision = false});
  final FinancePlan? plan;
  final bool revision;
  final List<EventOption> accounts;
  @override
  State<FinancePlanDialog> createState() => _FinancePlanDialogState();
}

class _FinancePlanDialogState extends State<FinancePlanDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.plan?.name ?? '');
  late final _purpose = TextEditingController(text: widget.plan?.purpose ?? '');
  late String _environment = widget.plan?.environment ?? 'SANDBOX';
  late final List<_BudgetRow> _rows =
      widget.plan?.items.map(_BudgetRow.new).toList() ?? [_BudgetRow(null)];
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _purpose.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final draft = FinancePlanDraft(_name.text, _purpose.text, _environment,
        _rows.map((r) => r.draft).toList());
    if (!draft.valid) {
      setState(() => _error = AppStrings.financeInvalid);
      return;
    }
    Navigator.pop(context, draft);
  }

  Widget _text(TextEditingController c, String label,
          {bool number = false,
          int max = 255,
          bool optional = false,
          bool readOnly = false}) =>
      TextFormField(
          controller: c,
          readOnly: readOnly,
          decoration: InputDecoration(labelText: label),
          maxLength: max,
          onChanged: number ? (_) => setState(() {}) : null,
          keyboardType: number ? TextInputType.number : TextInputType.text,
          validator: (v) => !optional && (v ?? '').trim().isEmpty
              ? AppStrings.financeInvalid
              : null);
  int? get _previewTotal {
    var total = 0;
    for (final row in _rows) {
      final quantity = int.tryParse(row.quantity.text);
      final cost = int.tryParse(row.cost.text);
      if (quantity == null ||
          cost == null ||
          quantity < 1 ||
          quantity > 1000000 ||
          cost < 0 ||
          cost > 999999999999) {
        return null;
      }
      final amount = quantity * cost;
      if (amount > 999999999999 - total) return null;
      total += amount;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: Text(widget.revision
              ? AppStrings.financeReviseBudget
              : widget.plan == null
                  ? AppStrings.financeCreatePlan
                  : AppStrings.financeEditPlan),
          content: SizedBox(
              width: 480,
              child: Form(
                  key: _form,
                  child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    _text(_name, AppStrings.financePlanName,
                        readOnly: widget.revision),
                    _text(_purpose, AppStrings.financePurpose,
                        max: 2000, readOnly: widget.revision),
                    DropdownButtonFormField<String>(
                        value: _environment,
                        decoration: const InputDecoration(
                            labelText: AppStrings.financeEnvironmentLabel),
                        items: [
                          for (final env in ['SANDBOX', 'LIVE'])
                            DropdownMenuItem(
                                value: env,
                                child: Text(AppStrings.financeEnvironment(env)))
                        ],
                        onChanged: widget.revision
                            ? null
                            : (v) {
                                if (v != null) setState(() => _environment = v);
                              }),
                    for (final row in _rows)
                      Card(
                          key: ObjectKey(row),
                          child: Padding(
                              padding: const EdgeInsets.all(AppSizes.small),
                              child: Column(children: [
                                _text(row.name, AppStrings.financeItemName,
                                    readOnly: widget.revision && row.existing),
                                _text(row.description,
                                    AppStrings.financeDescription,
                                    optional: true,
                                    max: 2000,
                                    readOnly: widget.revision && row.existing),
                                _text(row.quantity,
                                    AppStrings.financeQuantityInput,
                                    number: true, max: 7),
                                _text(row.cost, AppStrings.financeUnitCost,
                                    number: true, max: 12),
                                DropdownButtonFormField<int>(
                                    isExpanded: true,
                                    value: row.assignee,
                                    decoration: const InputDecoration(
                                        labelText: AppStrings.financeAssignee),
                                    items: [
                                      const DropdownMenuItem(
                                          value: 0,
                                          child: Text(AppStrings.unassigned)),
                                      if (row.assignee != 0 &&
                                          !widget.accounts
                                              .any((a) => a.id == row.assignee))
                                        DropdownMenuItem(
                                            value: row.assignee,
                                            child: Text(AppStrings.optionId(
                                                row.assignee))),
                                      for (final a in widget.accounts)
                                        DropdownMenuItem(
                                            value: a.id, child: Text(a.name))
                                    ],
                                    onChanged: widget.revision && row.existing
                                        ? null
                                        : (v) => setState(
                                            () => row.assignee = v ?? 0)),
                                if (_rows.length > 1 &&
                                    (!widget.revision || !row.existing))
                                  IconButton(
                                      onPressed: () => setState(() {
                                            _rows.remove(row);
                                            row.dispose();
                                          }),
                                      icon: const Icon(
                                          Icons.remove_circle_outline)),
                              ]))),
                    OutlinedButton(
                        onPressed: _rows.length >= 100
                            ? null
                            : () => setState(() => _rows.add(_BudgetRow(null))),
                        child: const Text(AppStrings.financeAddItem)),
                    DonationAmount(
                      label: AppStrings.financeBudget,
                      amount: _previewTotal,
                      prominent: true,
                    ),
                    if (_error != null) Text(_error!),
                  ])))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(AppStrings.cancel)),
            FilledButton(
                onPressed: _submit, child: const Text(AppStrings.saveEvent))
          ]);
}

class _BudgetRow {
  _BudgetRow(FinanceBudgetItem? item)
      : existing = item != null,
        name = TextEditingController(text: item?.name ?? ''),
        description = TextEditingController(text: item?.description ?? ''),
        quantity = TextEditingController(text: '${item?.quantity ?? 1}'),
        cost = TextEditingController(text: '${item?.unitCost ?? 0}'),
        assignee = item?.assigneeId ?? 0;
  final bool existing;
  final TextEditingController name, description, quantity, cost;
  int assignee;
  BudgetDraft get draft => BudgetDraft(name.text,
      int.tryParse(quantity.text) ?? 0, int.tryParse(cost.text) ?? -1,
      description: description.text,
      assigneeId: assignee == 0 ? null : assignee);
  void dispose() {
    name.dispose();
    description.dispose();
    quantity.dispose();
    cost.dispose();
  }
}

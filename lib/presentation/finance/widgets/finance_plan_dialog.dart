import 'package:flutter/material.dart';
import '../../../domain/models/event_finance.dart';
import '../../../domain/models/event_options.dart';
import '../../../domain/models/finance_management.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_sizes.dart';

class FinancePlanDialog extends StatefulWidget {
  const FinancePlanDialog({super.key, this.plan, required this.accounts});
  final FinancePlan? plan;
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
          {bool number = false, int max = 255, bool optional = false}) =>
      TextFormField(
          controller: c,
          decoration: InputDecoration(labelText: label),
          maxLength: max,
          keyboardType: number ? TextInputType.number : TextInputType.text,
          validator: (v) => !optional && (v ?? '').trim().isEmpty
              ? AppStrings.financeInvalid
              : null);
  @override
  Widget build(BuildContext context) => AlertDialog(
          title: Text(widget.plan == null
              ? AppStrings.financeCreatePlan
              : AppStrings.financeEditPlan),
          content: SizedBox(
              width: 480,
              child: Form(
                  key: _form,
                  child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    _text(_name, AppStrings.financePlanName),
                    _text(_purpose, AppStrings.financePurpose, max: 2000),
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
                        onChanged: (v) {
                          if (v != null) setState(() => _environment = v);
                        }),
                    for (final row in _rows)
                      Card(
                          key: ObjectKey(row),
                          child: Padding(
                              padding: const EdgeInsets.all(AppSizes.small),
                              child: Column(children: [
                                _text(row.name, AppStrings.financeItemName),
                                _text(row.description,
                                    AppStrings.financeDescription,
                                    optional: true, max: 2000),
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
                                    onChanged: (v) =>
                                        setState(() => row.assignee = v ?? 0)),
                                if (_rows.length > 1)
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
      : name = TextEditingController(text: item?.name ?? ''),
        description = TextEditingController(text: item?.description ?? ''),
        quantity = TextEditingController(text: '${item?.quantity ?? 1}'),
        cost = TextEditingController(text: '${item?.unitCost ?? 0}'),
        assignee = item?.assigneeId ?? 0;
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

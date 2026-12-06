import 'event_finance.dart';

class BudgetDraft {
  const BudgetDraft(this.name, this.quantity, this.unitCost,
      {this.description, this.assigneeId});
  final String name;
  final int quantity, unitCost;
  final String? description;
  final int? assigneeId;
  int get total => quantity * unitCost;
  bool get valid =>
      name.trim().isNotEmpty &&
      name.trim().length <= 255 &&
      quantity >= 1 &&
      quantity <= 1000000 &&
      unitCost >= 0 &&
      unitCost <= 999999999999 &&
      total <= 999999999999 &&
      (description?.length ?? 0) <= 2000 &&
      (assigneeId == null || assigneeId! > 0);
  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'quantity': quantity,
        'unitCost': unitCost,
        if (description?.trim().isNotEmpty == true)
          'description': description!.trim(),
        if (assigneeId != null) 'assigneeId': assigneeId
      };
}

class FinancePlanDraft {
  const FinancePlanDraft(this.name, this.purpose, this.environment, this.items);
  final String name, purpose, environment;
  final List<BudgetDraft> items;
  bool get valid =>
      name.trim().isNotEmpty &&
      name.trim().length <= 255 &&
      purpose.trim().isNotEmpty &&
      purpose.trim().length <= 2000 &&
      const {'SANDBOX', 'LIVE'}.contains(environment) &&
      items.isNotEmpty &&
      items.length <= 100 &&
      items.every((i) => i.valid) &&
      items.fold<int>(0, (sum, i) => sum + i.total) > 0 &&
      items.fold<int>(0, (sum, i) => sum + i.total) <= 999999999999;
  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'purpose': purpose.trim(),
        'environment': environment,
        'items': items.map((i) => i.toJson()).toList()
      };
}

class FinanceCommand {
  const FinanceCommand(this.path, this.method, this.body, this.resourceType,
      {this.id});
  final String path, method, resourceType;
  final Map<String, dynamic> body;
  final int? id;
  factory FinanceCommand.plan(FinancePlanDraft draft, FinancePlan? plan) =>
      FinanceCommand(
          '/plan',
          plan == null ? 'POST' : 'PUT',
          {
            ...draft.toJson(),
            if (plan != null) 'expectedVersion': plan.version
          },
          'PLAN',
          id: plan?.id);
  factory FinanceCommand.reviseBudget(
      FinancePlan plan, FinancePlanDraft draft, String reason) {
    if (!draft.valid ||
        draft.items.length < plan.items.length ||
        reason.trim().isEmpty ||
        reason.trim().length > 2000) {
      throw ArgumentError('Invalid budget revision');
    }
    return FinanceCommand(
        '/plan/budget',
        'PATCH',
        {
          'expectedVersion': plan.version,
          'reason': reason.trim(),
          'items': [
            for (var i = 0; i < plan.items.length; i++)
              {
                'id': plan.items[i].id,
                'quantity': draft.items[i].quantity,
                'unitCost': draft.items[i].unitCost,
              },
          ],
          if (draft.items.length > plan.items.length)
            'newItems': draft.items
                .skip(plan.items.length)
                .map((i) => i.toJson())
                .toList(),
        },
        'PLAN',
        id: plan.id);
  }

  factory FinanceCommand.collectionDeadline(
          FinancePlan plan, String? closesAt, String reason) =>
      FinanceCommand(
          '/plan/collection-deadline',
          'PATCH',
          {
            'expectedVersion': plan.version,
            'reason': reason.trim(),
            'closesAt': closesAt,
          },
          'PLAN',
          id: plan.id);

  factory FinanceCommand.progress(FinanceBudgetItem item, String workState) =>
      FinanceCommand(
          '/plan/items/${item.id}/progress',
          'PATCH',
          {'expectedVersion': item.version, 'workState': workState},
          'BUDGET_ITEM',
          id: item.id);
  factory FinanceCommand.action(String path, String type, int id, int version,
          String action, String reason,
          {int? amount, int? proofId, String? reference, String? occurredAt}) =>
      FinanceCommand(
          '$path/actions',
          'POST',
          {
            'expectedVersion': version,
            'action': action,
            'reason': reason.trim(),
            if (amount != null) 'amount': amount,
            if (proofId != null) 'proofId': proofId,
            if (reference != null) 'reference': reference.trim(),
            if (occurredAt != null) 'occurredAt': occurredAt
          },
          type,
          id: id);
}

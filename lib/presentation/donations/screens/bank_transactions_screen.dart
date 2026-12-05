import 'package:flutter/material.dart';
import '../../../application/donations/bank_transactions_controller.dart';
import '../../../domain/models/bank_transaction.dart';
import '../../../domain/repositories/donation_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../widgets/bank_review_dialog.dart';
import '../widgets/donation_amount.dart';

class BankTransactionsScreen extends StatefulWidget {
  const BankTransactionsScreen({super.key, required this.repository});
  final DonationRepository repository;
  @override
  State<BankTransactionsScreen> createState() => _BankTransactionsScreenState();
}

class _BankTransactionsScreenState extends State<BankTransactionsScreen> {
  late final controller = BankTransactionsController(widget.repository)..open();
  bool _reviewOnly = false;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _review(BankTransaction item, {required bool match}) async {
    final input = await showDialog<BankReviewInput>(
        context: context,
        builder: (_) =>
            BankReviewDialog(controller: controller, item: item, match: match));
    if (!mounted || !controller.active || input == null) return;
    await controller.review(item, input.reason, donationId: input.donationId);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.bankTransactions)),
        body: SafeArea(
            child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  if (!controller.owner) {
                    return controller.busy
                        ? const LoadingView()
                        : ErrorRetryView(
                            message: controller.error ?? AppStrings.forbidden,
                            onRetry: controller.open);
                  }
                  return PagedList<BankTransaction>(
                    controller: controller.pages,
                    matches: (item) => !_reviewOnly || item.canReview,
                    emptyText: AppStrings.bankTransactionsEmpty,
                    header: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(AppStrings.donationNotBankBalance),
                          const Text(AppStrings.bankReviewNotice),
                          SwitchListTile(
                              title: const Text(AppStrings.bankReviewRequired),
                              value: _reviewOnly,
                              onChanged: (value) =>
                                  setState(() => _reviewOnly = value)),
                          if (controller.busy) const LoadingView(),
                          if (controller.error != null)
                            ErrorRetryView(
                                message: controller.error!,
                                onRetry: controller.open),
                          if (controller.blocked)
                            const Text(AppStrings.configReload),
                          OutlinedButton(
                              onPressed:
                                  controller.busy ? null : controller.open,
                              child: const Text(AppStrings.donationCheck)),
                        ]),
                    itemBuilder: (context, item) => Card(
                        child: Padding(
                      padding: const EdgeInsets.all(AppSizes.medium),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(AppStrings.bankDirection(item.direction),
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(item.transactionId),
                            Text(AppStrings.bankTransactionState(item.status)),
                            if (item.reason != null)
                              Text(AppStrings.bankTransactionReason(
                                  item.reason!)),
                            if (item.reviewReason != null)
                              Text(item.reviewReason!),
                            Text(DateFormatter.eventTime(item.occurredAt) ??
                                AppStrings.donationUnknown),
                            DonationAmount(
                                label: AppStrings.donationAmountVnd,
                                direction: item.direction == 'credit'
                                    ? MoneyDirection.income
                                    : item.direction == 'debit'
                                        ? MoneyDirection.expense
                                        : MoneyDirection.neutral,
                                amount: item.amount),
                            if (item.content != null) Text(item.content!),
                            if (item.donationId != null)
                              Text(AppStrings.bankMatchedDonation(
                                  item.donationId!)),
                            if (item.canReview)
                              Wrap(spacing: AppSizes.small, children: [
                                if (item.canMatch)
                                  OutlinedButton(
                                      onPressed: controller.busy ||
                                              controller.blocked
                                          ? null
                                          : () => _review(item, match: true),
                                      child: const Text(AppStrings.bankMatch)),
                                OutlinedButton(
                                    onPressed:
                                        controller.busy || controller.blocked
                                            ? null
                                            : () => _review(item, match: false),
                                    child: const Text(AppStrings.bankIgnore)),
                              ]),
                          ]),
                    )),
                  );
                })),
      );
}

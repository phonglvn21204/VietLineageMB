import 'package:flutter/material.dart';
import '../../../application/donations/bank_transactions_controller.dart';
import '../../../domain/models/bank_transaction.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/models/donation_configuration.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/app_dropdown.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import 'donation_amount.dart';

class BankReviewInput {
  const BankReviewInput(this.reason, this.donationId);
  final String reason;
  final int? donationId;
}

class BankReviewDialog extends StatefulWidget {
  const BankReviewDialog(
      {super.key,
      required this.controller,
      required this.item,
      required this.match});
  final BankTransactionsController controller;
  final BankTransaction item;
  final bool match;
  @override
  State<BankReviewDialog> createState() => _BankReviewDialogState();
}

class _BankReviewDialogState extends State<BankReviewDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  List<Donation> _items = const [];
  int? _id;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.match) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.controller.candidates(widget.item);
      if (mounted) setState(() => _items = items);
    } catch (cause) {
      if (mounted) setState(() => _error = displayError(cause));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title:
            Text(widget.match ? AppStrings.bankMatch : AppStrings.bankIgnore),
        content: Form(
            key: _form,
            child: SingleChildScrollView(
                child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(AppStrings.bankReviewNotice),
                DonationAmount(
                    label: AppStrings.donationAmountVnd,
                    amount: widget.item.amount),
                if (widget.match) ...[
                  if (_loading)
                    const LoadingView()
                  else if (_error != null)
                    ErrorRetryView(message: _error!, onRetry: _load)
                  else if (_items.isEmpty)
                    const Text(AppStrings.bankNoMatch)
                  else
                    AppDropdown<int>(
                        value: _id,
                        decoration: const InputDecoration(
                            labelText: AppStrings.donationDetail),
                        items: [
                          for (final item in _items)
                            DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                    '#${item.id} · ${item.donorName ?? AppStrings.donationDonorUnknown}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: (value) => setState(() => _id = value)),
                ],
                TextFormField(
                    controller: _reason,
                    maxLength: 2000,
                    decoration: const InputDecoration(
                        labelText: AppStrings.bankReviewReason),
                    validator: (value) =>
                        validConfigText(value?.trim(), 2000, required: true)
                            ? null
                            : AppStrings.configInvalid),
              ],
            ))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(AppStrings.cancel)),
          FilledButton(
              onPressed: widget.match &&
                      (_id == null || _loading || _error != null)
                  ? null
                  : () {
                      if (_form.currentState!.validate()) {
                        Navigator.pop(
                            context, BankReviewInput(_reason.text.trim(), _id));
                      }
                    },
              child: const Text(AppStrings.confirm)),
        ],
      );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/models/donation_operation.dart';
import '../../../domain/models/donation_configuration.dart';
import '../../../shared_ui/constants/app_strings.dart';
import 'donation_amount.dart';

class DonationOperationDialog extends StatefulWidget {
  const DonationOperationDialog({super.key, required this.action, required this.donation, this.child});
  final DonationOperation action;
  final Donation donation;
  final RefundRequest? child;
  @override
  State<DonationOperationDialog> createState() => _DonationOperationDialogState();
}

class _DonationOperationDialogState extends State<DonationOperationDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _amount = TextEditingController();
  final _bank = TextEditingController();
  final _number = TextEditingController();
  final _holder = TextEditingController();
  bool _noOutstanding = false, _invalid = false;
  bool get _request => widget.action == DonationOperation.requestRefund;
  bool get _approve => widget.action == DonationOperation.approveRefund;
  bool get _release => widget.action == DonationOperation.releaseRefund;

  @override
  void dispose() {
    for (final value in [_reason, _amount, _bank, _number, _holder]) {
      value.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final input = DonationOperationInput(action: widget.action, child: widget.child,
      reason: _reason.text.trim(), amount: DonationInput.parseAmount(_amount.text),
      bankCode: _bank.text.trim(), accountNumber: _number.text.trim(),
      holderName: _holder.text.trim(), noOutstandingTransfer: _noOutstanding);
    if (!input.valid(widget.donation)) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, input);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(AppStrings.donationOperation(widget.action.name)),
    content: Form(key: _form, child: SingleChildScrollView(child: Column(
      mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text(AppStrings.refundNotTransfer),
        if (_request || _approve) ...[
          DonationAmount(label: AppStrings.refundAvailable, amount: availableRefund(widget.donation)),
          if (_approve) DonationAmount(label: AppStrings.refundRequested, amount: widget.child!.requested),
          TextFormField(controller: _amount, keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: AppStrings.donationAmountVnd)),
        ],
        if (_request)
          for (final (controller, label, limit) in [
            (_bank, AppStrings.fundIdentity, 20), (_number, AppStrings.donationAccount, 64),
            (_holder, AppStrings.donationHolder, 120),
          ])
            TextFormField(controller: controller, maxLength: limit,
              decoration: InputDecoration(labelText: label)),
        TextFormField(controller: _reason, maxLength: 2000,
          decoration: const InputDecoration(labelText: AppStrings.bankReviewReason),
          validator: (value) => validConfigText(value?.trim(), 2000, required: true) ? null : AppStrings.configInvalid),
        if (_release)
          CheckboxListTile(value: _noOutstanding,
            onChanged: (value) => setState(() => _noOutstanding = value == true),
            title: const Text(AppStrings.refundReleaseConfirm)),
        if (_invalid) const Text(AppStrings.configInvalid),
      ],
    ))),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text(AppStrings.cancel)),
      FilledButton(onPressed: _release && !_noOutstanding ? null : _submit,
        child: const Text(AppStrings.confirm)),
    ],
  );
}

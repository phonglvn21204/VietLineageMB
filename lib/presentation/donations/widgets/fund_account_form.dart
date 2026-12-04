import 'package:flutter/material.dart';
import '../../../domain/models/donation_configuration.dart';
import '../../../shared_ui/constants/app_strings.dart';

class FundAccountForm extends StatefulWidget {
  const FundAccountForm({super.key, this.original});
  final FundAccount? original;

  @override
  State<FundAccountForm> createState() => _FundAccountFormState();
}

class _FundAccountFormState extends State<FundAccountForm> {
  final _form = GlobalKey<FormState>();
  late final _bank = TextEditingController(text: widget.original?.bankSource);
  late final _number =
      TextEditingController(text: widget.original?.accountNumber);
  late final _holder = TextEditingController(text: widget.original?.holderName);
  late bool _enabled = widget.original?.enabled ?? false;

  @override
  void dispose() {
    _bank.dispose();
    _number.dispose();
    _holder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.original == null
            ? AppStrings.fundCreate
            : AppStrings.fundEdit),
        content: Form(
            key: _form,
            child: SingleChildScrollView(
                child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(AppStrings.fundDeclared),
                const Text(AppStrings.fundVersionNotice),
                for (final (controller, label, limit, immutable) in [
                  (_bank, AppStrings.fundIdentity, 64, true),
                  (_number, AppStrings.donationAccount, 64, true),
                  (_holder, AppStrings.donationHolder, 255, false),
                ])
                  TextFormField(
                      controller: controller,
                      enabled: widget.original == null || !immutable,
                      maxLength: limit,
                      decoration: InputDecoration(labelText: label),
                      validator: (value) =>
                          validConfigText(value, limit, required: true) &&
                                  (!immutable || value == value?.trim())
                              ? null
                              : AppStrings.configInvalid),
                SwitchListTile(
                    title: const Text(AppStrings.fundEnabled),
                    value: _enabled,
                    onChanged: (value) => setState(() => _enabled = value)),
              ],
            ))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(AppStrings.cancel)),
          FilledButton(
              onPressed: () {
                if (_form.currentState!.validate()) {
                  Navigator.pop(
                      context,
                      FundAccountInput(
                          bankSource: _bank.text,
                          accountNumber: _number.text,
                          holderName: _holder.text.trim(),
                          enabled: _enabled));
                }
              },
              child: const Text(AppStrings.confirm)),
        ],
      );
}

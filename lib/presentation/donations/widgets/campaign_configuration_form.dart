import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../../../application/donations/donation_configuration_controller.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/models/donation_configuration.dart';
import '../../../domain/models/event_calendar.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/app_dropdown.dart';

class CampaignConfigurationForm extends StatefulWidget {
  const CampaignConfigurationForm(
      {super.key, required this.controller, this.initialEventId});
  final DonationConfigurationController controller;
  final int? initialEventId;
  @override
  State<CampaignConfigurationForm> createState() =>
      _CampaignConfigurationFormState();
}

class _CampaignConfigurationFormState extends State<CampaignConfigurationForm> {
  final _form = GlobalKey<FormState>();
  DonationCampaign? get original => widget.controller.original;
  bool get draft => original == null || original!.status == 'DRAFT';
  late final _name = TextEditingController(text: original?.name);
  late final _purpose = TextEditingController(text: original?.purpose);
  late final _rules = TextEditingController(text: original?.cancellationRules);
  late final _support = TextEditingController(text: original?.supportContact);
  late final _target =
      TextEditingController(text: original?.targetAmount?.toString());
  late final _start = TextEditingController(text: _wire(original?.opensAt));
  late final _end = TextEditingController(text: _wire(original?.closesAt));
  late int _event = original != null
      ? -1
      : widget.controller.eventOptions.any((e) => e.id == widget.initialEventId)
          ? widget.initialEventId!
          : 0;
  int _fund = -1;
  bool _invalid = false;

  String? _wire(String? value) {
    final parsed = EventCalendar.parse(value);
    return parsed == null ? value : EventCalendar.wire(parsed);
  }

  String? _optional(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  @override
  void dispose() {
    for (final c in [
      _name,
      _purpose,
      _rules,
      _support,
      _target,
      _start,
      _end
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FundAccount? fund;
    for (final item in widget.controller.funds) {
      if (item.id == _fund) fund = item;
    }
    final value = CampaignInput(
        name: _name.text,
        purpose: _optional(_purpose),
        cancellationRules: _optional(_rules),
        supportContact: _optional(_support),
        targetAmount: DonationInput.parseAmount(_target.text),
        opensAt: _optional(_start),
        closesAt: _optional(_end),
        changeEvent: _event >= 0,
        eventId: _event > 0 ? _event : null,
        changeFund: _fund >= 0,
        fund: fund);
    if (!value.valid(original: original) ||
        (_target.text.isNotEmpty && value.targetAmount == null)) {
      setState(() => _invalid = true);
      return;
    }
    final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text(AppStrings.confirm),
              content: const Text(AppStrings.configConfirm),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text(AppStrings.cancel)),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text(AppStrings.confirm)),
              ],
            ));
    if (!mounted || ok != true) return;
    final result = await widget.controller.saveCampaign(value);
    // Parent owns the busy/error state; it may rebuild and unmount this form.
    if (result != null && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) => Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(AppSizes.medium),
        children: [
          if (original?.status == 'CANCELLED')
            const Text(AppStrings.forbidden)
          else ...[
            if (draft) ...[
              for (final (controller, label, limit, required) in [
                (_name, AppStrings.campaignName, 255, true),
                (_purpose, AppStrings.campaignPurpose, 2000, false),
                (_rules, AppStrings.donationCancellationRules, 2000, false),
              ])
                TextFormField(
                    controller: controller,
                    maxLength: limit,
                    decoration: InputDecoration(labelText: label),
                    validator: (value) => validConfigText(value?.trim(), limit,
                            required: required)
                        ? null
                        : AppStrings.configInvalid),
              TextFormField(
                  controller: _target,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                      labelText: AppStrings.donationTarget)),
              for (final (controller, label) in [
                (_start, AppStrings.campaignStart),
                (_end, AppStrings.campaignEnd),
              ])
                TextFormField(
                    controller: controller,
                    maxLength: 19,
                    decoration: InputDecoration(
                        labelText: label, hintText: AppStrings.configDateHint)),
              AppDropdown<int>(
                  value: _event,
                  decoration:
                      const InputDecoration(labelText: AppStrings.events),
                  items: [
                    if (original != null)
                      const DropdownMenuItem(
                          value: -1, child: Text(AppStrings.configKeep)),
                    const DropdownMenuItem(
                        value: 0, child: Text(AppStrings.none)),
                    for (final e in widget.controller.eventOptions)
                      DropdownMenuItem(
                          value: e.id,
                          child: Text(e.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (value) => setState(() => _event = value ?? 0)),
              const SizedBox(height: AppSizes.small),
              AppDropdown<int>(
                  value: _fund,
                  decoration:
                      const InputDecoration(labelText: AppStrings.fundManage),
                  items: [
                    const DropdownMenuItem(
                        value: -1, child: Text(AppStrings.configKeep)),
                    const DropdownMenuItem(
                        value: 0, child: Text(AppStrings.none)),
                    for (final account in widget.controller.funds)
                      if (account.enabled)
                        DropdownMenuItem(
                            value: account.id,
                            child: Text(
                                '${account.bankSource} · ${account.holderName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (value) => setState(() => _fund = value ?? -1)),
              const Text(AppStrings.fundDeclared),
            ],
            TextFormField(
                controller: _support,
                maxLength: 500,
                decoration: const InputDecoration(
                    labelText: AppStrings.donationSupport),
                validator: (value) =>
                    validConfigText(value?.trim(), 500, required: !draft)
                        ? null
                        : AppStrings.configInvalid),
            if (_invalid) const Text(AppStrings.configInvalid),
            FilledButton(
                onPressed: widget.controller.canSave ? _submit : null,
                child: const Text(AppStrings.saveEvent)),
          ],
        ],
      ));
}

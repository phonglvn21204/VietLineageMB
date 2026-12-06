import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../application/donations/donation_configuration_controller.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/models/donation_configuration.dart';
import '../../../domain/models/event_calendar.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/app_dropdown.dart';
import '../../events/widgets/event_date_field.dart';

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
  late String? _start = _wire(original?.opensAt);
  late String? _end = _wire(original?.closesAt);
  late int _event = original != null
      ? -1
      : widget.controller.eventOptions.any((e) => e.id == widget.initialEventId)
          ? widget.initialEventId!
          : 0;
  late int _fund = original == null ? 0 : -1;
  bool _invalid = false;

  String? _wire(String? value) {
    final parsed = EventCalendar.parse(value);
    return parsed == null ? value : EventCalendar.wire(parsed);
  }

  DateTime? get _startDate => EventCalendar.parse(_start);
  DateTime? get _endDate => EventCalendar.parse(_end);

  String? get _startError =>
      _start != null && _startDate == null ? AppStrings.configInvalid : null;

  String? get _endError {
    if (_end == null) return null;
    if (_endDate == null) return AppStrings.configInvalid;
    if (_startDate == null) return AppStrings.campaignStartRequired;
    if (!_endDate!.isAfter(_startDate!)) {
      return AppStrings.campaignEndAfterStart;
    }
    return null;
  }

  String? _optional(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  @override
  void dispose() {
    for (final c in [_name, _purpose, _rules, _support, _target]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate() ||
        (draft && (_startError != null || _endError != null))) {
      return;
    }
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
        opensAt: _start,
        closesAt: _end,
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
              const SizedBox(height: AppSizes.small),
              EventDateField(
                key: const ValueKey('campaign-start-date'),
                label: AppStrings.campaignStart,
                value: _startDate,
                error: _startError,
                enabled: widget.controller.canSave,
                alwaysUse24HourFormat: true,
                onChanged: (date) => setState(() {
                  _start = date == null ? null : EventCalendar.wire(date);
                  _invalid = false;
                }),
              ),
              EventDateField(
                key: const ValueKey('campaign-end-date'),
                label: AppStrings.campaignEnd,
                value: _endDate,
                initialValue: _startDate,
                error: _endError,
                enabled: widget.controller.canSave,
                alwaysUse24HourFormat: true,
                onChanged: (date) => setState(() {
                  _end = date == null ? null : EventCalendar.wire(date);
                  _invalid = false;
                }),
              ),
              const SizedBox(height: AppSizes.small),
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
                    if (original != null)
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

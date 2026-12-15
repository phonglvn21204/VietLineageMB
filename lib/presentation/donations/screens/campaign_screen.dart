import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../../../application/donations/campaign_controller.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/repositories/donation_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/app_section.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/donation_amount.dart';
import '../widgets/campaign_progress.dart';
import '../widgets/campaign_actions.dart';

class CampaignScreen extends StatefulWidget {
  const CampaignScreen({super.key, required this.repository, required this.id});
  final DonationRepository repository;
  final int id;

  @override
  State<CampaignScreen> createState() => _CampaignScreenState();
}

class _CampaignScreenState extends State<CampaignScreen> {
  late final CampaignController controller;
  final _amount = TextEditingController();
  final _message = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    controller = CampaignController(widget.repository, widget.id)..open();
  }

  @override
  void dispose() {
    controller.dispose();
    _amount.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (controller.busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (!controller.uncertain) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(AppStrings.donationCreate),
          content: Text(AppStrings.donationConfirm(
              donationMoney(DonationInput.parseAmount(_amount.text)))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(AppStrings.cancel)),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(AppStrings.confirm)),
          ],
        ),
      );
      if (!mounted || ok != true) return;
    }
    final id = await controller.submit(_amount.text, _message.text);
    if (!mounted || id == null) return;
    _amount.clear();
    _message.clear();
    await context
        .push<void>(AppRoutes.donationDetail(widget.repository.clanId, id));
    if (mounted) await controller.open();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.donationCampaign)),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final item = controller.campaign;
              final totals = controller.summary;
              if (item == null) {
                return controller.busy
                    ? const LoadingView()
                    : ErrorRetryView(
                        message: controller.error ?? AppStrings.unknownError,
                        onRetry: controller.open);
              }
              return Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(AppSizes.medium),
                  children: [
                    AppSection(
                        title: item.name ?? AppStrings.donationUnknown,
                        children: [
                          Text(AppStrings.campaignStatus(item.status)),
                          Text(item.purpose ?? AppStrings.none),
                          if (item.opensAt != null)
                            Text(AppStrings.donationOpens(
                                DateFormatter.eventTime(item.opensAt) ??
                                    item.opensAt!)),
                          if (item.closesAt != null)
                            Text(AppStrings.donationCloses(
                                DateFormatter.eventTime(item.closesAt) ??
                                    item.closesAt!)),
                          if (item.supportContact != null) ...[
                            const Text(AppStrings.donationSupport),
                            Text(item.supportContact!),
                          ],
                          if (item.cancellationRules != null) ...[
                            const Text(AppStrings.donationCancellationRules),
                            Text(item.cancellationRules!),
                          ],
                          if (item.eventId case final int eventId)
                            TextButton(
                                onPressed: () => context.push<void>(
                                    AppRoutes.eventDetail(
                                        widget.repository.clanId, eventId)),
                                child: const Text(AppStrings.eventDetail)),
                        ]),
                    if (totals != null)
                      AppSection(title: AppStrings.donationSummary, children: [
                        DonationAmount(
                            label: AppStrings.donationReceived,
                            amount: totals.originalReceived),
                        DonationAmount(
                            label: AppStrings.donationNet,
                            amount: totals.netRecordedReceived),
                        CampaignProgress(campaign: item, summary: totals),
                        const Text(AppStrings.donationNotBankBalance),
                      ]),
                    if (controller.owner && item.status != 'CANCELLED')
                      OutlinedButton(
                        onPressed: controller.busy || controller.uncertain
                            ? null
                            : () async {
                                await context.push<void>(AppRoutes.campaignEdit(
                                    widget.repository.clanId, item.id));
                                if (mounted) await controller.open();
                              },
                        child: const Text(AppStrings.campaignEdit),
                      ),
                    if (controller.owner)
                      CampaignActions(controller: controller),
                    if (controller.ownerError != null)
                      Text(controller.ownerError == AppStrings.forbidden
                          ? AppStrings.forbidden
                          : AppStrings.permissionUnknown),
                    if (item.acceptsDonation || controller.uncertain)
                      AppSection(title: AppStrings.donationCreate, children: [
                        TextFormField(
                          key: const ValueKey('donation-amount'),
                          controller: _amount,
                          enabled: !controller.busy && !controller.uncertain,
                          decoration: const InputDecoration(
                              labelText: AppStrings.donationAmountVnd),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          validator: (value) =>
                              DonationInput.parseAmount(value ?? '') == null
                                  ? AppStrings.donationAmountInvalid
                                  : null,
                        ),
                        TextFormField(
                          controller: _message,
                          enabled: !controller.busy && !controller.uncertain,
                          maxLength: 255,
                          decoration: const InputDecoration(
                              labelText: AppStrings.donationMessage),
                          validator: (value) =>
                              !DonationInput.validMessage(value ?? '')
                                  ? AppStrings.donationMessageInvalid
                                  : null,
                        ),
                        const Text(AppStrings.donationCreateNotice),
                        FilledButton(
                          onPressed: controller.busy ? null : _submit,
                          child: Text(controller.uncertain
                              ? AppStrings.donationReplay
                              : AppStrings.donationCreate),
                        ),
                      ])
                    else
                      const Text(AppStrings.donationClosed),
                    if (controller.busy) const LoadingView(),
                    if (controller.error != null)
                      Text(controller.error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    if (!controller.uncertain)
                      OutlinedButton(
                          onPressed: controller.busy ? null : controller.open,
                          child: const Text(AppStrings.donationCheck)),
                  ],
                ),
              );
            },
          ),
        ),
      );
}

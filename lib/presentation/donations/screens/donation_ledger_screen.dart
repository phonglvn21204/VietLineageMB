import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_routes.dart';
import '../../../application/donations/donation_ledger_controller.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/repositories/donation_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/app_dropdown.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../widgets/donation_amount.dart';

class DonationLedgerScreen extends StatefulWidget {
  const DonationLedgerScreen({super.key, required this.repository});
  final DonationRepository repository;

  @override
  State<DonationLedgerScreen> createState() => _DonationLedgerScreenState();
}

class _DonationLedgerScreenState extends State<DonationLedgerScreen> {
  late final controller = DonationLedgerController(widget.repository)..open();
  String _status = '';
  int _campaign = 0;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _open(Donation item) async {
    await context.push<void>(AppRoutes.donationDetail(item.clanId, item.id));
    if (mounted && controller.active) await controller.open();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.donationLedger)),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              if (controller.busy) return const LoadingView();
              if (!controller.owner) {
                return ErrorRetryView(
                    message: controller.error ?? AppStrings.forbidden,
                    onRetry: controller.open);
              }
              final campaigns = controller.campaigns;
              final selected =
                  campaigns.any((c) => c.id == _campaign) ? _campaign : 0;
              return PagedList<Donation>(
                controller: controller.pages,
                emptyText: AppStrings.donationLedgerEmpty,
                matches: (item) =>
                    (selected == 0 || item.campaignId == selected) &&
                    (_status.isEmpty || donationStatus(item) == _status),
                header: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(AppStrings.donationNotBankBalance),
                    AppDropdown<int>(
                      value: selected,
                      decoration: const InputDecoration(
                          labelText: AppStrings.donationCampaigns),
                      items: [
                        const DropdownMenuItem(
                            value: 0, child: Text(AppStrings.all)),
                        for (final campaign in campaigns)
                          DropdownMenuItem(
                              value: campaign.id,
                              child: Text(
                                  campaign.name ??
                                      AppStrings.optionId(campaign.id),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (value) =>
                          setState(() => _campaign = value ?? 0),
                    ),
                    const SizedBox(height: AppSizes.small),
                    AppDropdown<String>(
                      value: _status,
                      decoration: const InputDecoration(
                          labelText: AppStrings.eventStatusLabel),
                      items: [
                        const DropdownMenuItem(
                            value: '', child: Text(AppStrings.all)),
                        for (final label in [
                          AppStrings.donationPending,
                          AppStrings.donationConfirmed,
                          AppStrings.donationFailed,
                          AppStrings.donationPartial,
                          AppStrings.donationRefunded,
                          AppStrings.donationLegacy,
                        ])
                          DropdownMenuItem(
                              value: label,
                              child: Text(label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (value) =>
                          setState(() => _status = value ?? ''),
                    ),
                    if (controller.error != null)
                      ErrorRetryView(
                          message: controller.error!, onRetry: controller.open),
                    TextButton(
                        onPressed: controller.open,
                        child: const Text(AppStrings.donationCheck)),
                  ],
                ),
                itemBuilder: (context, item) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(item.donorName ?? AppStrings.donationDonorUnknown,
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(controller.name(item.campaignId) ??
                            (item.campaignId == null
                                ? AppStrings.donationUnknown
                                : AppStrings.optionId(item.campaignId!))),
                        Text(donationStatus(item)),
                        Text(DateFormatter.eventTime(item.createdAt) ??
                            AppStrings.donationUnknown),
                        DonationAmount(
                            label: AppStrings.donationDeclared,
                            amount: item.declaredAmount),
                        DonationAmount(
                            label: AppStrings.donationReceived,
                            direction: MoneyDirection.income,
                            amount: item.confirmedAmount),
                        DonationAmount(
                            label: AppStrings.donationRefund,
                            direction: MoneyDirection.expense,
                            amount: item.refundedAmount),
                        OutlinedButton(
                            onPressed: () => _open(item),
                            child: const Text(AppStrings.donationDetail)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
}

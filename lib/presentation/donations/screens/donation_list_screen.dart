import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_routes.dart';
import '../../../application/donations/donation_overview_controller.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/repositories/donation_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/app_dropdown.dart';
import '../../../shared_ui/widgets/app_section.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/heritage_hero.dart';
import '../widgets/campaign_overview_card.dart';
import '../widgets/donation_amount.dart';
import '../widgets/donation_management_panel.dart';
import '../../../shared_ui/widgets/heritage_section_title.dart';

class DonationListScreen extends StatefulWidget {
  const DonationListScreen({super.key, required this.repository, this.eventId});
  final DonationRepository repository;
  final int? eventId;

  @override
  State<DonationListScreen> createState() => _DonationListScreenState();
}

class _DonationListScreenState extends State<DonationListScreen> {
  late final DonationOverviewController controller;
  bool _mine = false;
  String _filter = '';
  int _campaignFilter = 0;

  @override
  void initState() {
    super.initState();
    controller =
        DonationOverviewController(widget.repository, eventId: widget.eventId)
          ..open();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await controller.open();
  }

  Future<void> _open(String route) async {
    await context.push<void>(route);
    if (mounted && widget.repository.sessionActive) await _refresh();
  }

  Future<void> _quickAdd() async {
    final choices = controller.acceptingCampaigns;
    if (choices.isEmpty) return;
    final id = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.medium),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.donationSelectCampaign,
                  style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: AppSizes.gap),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: choices.length,
                  itemBuilder: (_, index) {
                    final campaign = choices[index];
                    return ListTile(
                      title: Text(
                          campaign.name ?? AppStrings.optionId(campaign.id)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pop(sheetContext, campaign.id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted ||
        id == null ||
        !widget.repository.sessionActive ||
        !controller.acceptingCampaigns.any((campaign) => campaign.id == id)) {
      return;
    }
    await _open(AppRoutes.donationCampaign(widget.repository.clanId, id));
  }

  bool _matches(Donation item) =>
      (_campaignFilter == 0 || item.campaignId == _campaignFilter) &&
      (_filter.isEmpty || donationStatus(item) == _filter);

  Widget _overview() => AppSection(
        title: AppStrings.donationSummary,
        children: [
          if (controller.error != null)
            Text(controller.error!)
          else
            Text(AppStrings.donationCampaignCount(controller.campaigns.length)),
          DonationAmount(
              label: AppStrings.donationNet,
              direction: MoneyDirection.net,
              amount: controller.totalRecorded,
              prominent: true,
              dark: true),
          const Text(AppStrings.donationNotBankBalance),
          if (controller.owner)
            DonationAmount(
                label: AppStrings.donationOwnerPending,
                amount: controller.ownerPending),
          if (controller.ledgerError != null) Text(controller.ledgerError!),
          if (controller.personalError != null)
            Text(controller.personalError!)
          else
            Text(AppStrings.donationRegistrationCount(controller.mine.length)),
          DonationAmount(
              label: AppStrings.donationPersonalRecorded,
              direction: MoneyDirection.income,
              amount: controller.personalRecorded),
          DonationAmount(
              label: AppStrings.donationPersonalPending,
              amount: controller.personalPending),
          if (controller.campaigns.any((item) => item.error != null) ||
              controller.error != null ||
              controller.personalError != null ||
              controller.ledgerError != null)
            OutlinedButton(
                onPressed: _refresh, child: const Text(AppStrings.retry)),
        ],
      );

  Widget _filters() {
    final names =
        controller.campaigns.where((c) => c.campaign.name != null).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppDropdown<int>(
          value: names.any((c) => c.campaign.id == _campaignFilter)
              ? _campaignFilter
              : 0,
          decoration:
              const InputDecoration(labelText: AppStrings.donationCampaigns),
          items: [
            const DropdownMenuItem(value: 0, child: Text(AppStrings.all)),
            for (final item in names)
              DropdownMenuItem(
                  value: item.campaign.id,
                  child: Text(item.campaign.name!,
                      maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (value) => setState(() => _campaignFilter = value ?? 0),
        ),
        const SizedBox(height: AppSizes.small),
        AppDropdown<String>(
          value: _filter,
          decoration:
              const InputDecoration(labelText: AppStrings.eventStatusLabel),
          items: [
            const DropdownMenuItem(value: '', child: Text(AppStrings.all)),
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
                      maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (value) => setState(() => _filter = value ?? ''),
        ),
        TextButton(
            onPressed: () => setState(() {
                  _filter = '';
                  _campaignFilter = 0;
                }),
            child: const Text(AppStrings.resetFilters)),
      ],
    );
  }

  Widget _receipt(Donation item) => Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  controller.campaignName(item.campaignId) ??
                      (item.campaignId == null
                          ? AppStrings.donationUnknown
                          : AppStrings.optionId(item.campaignId!)),
                  style: Theme.of(context).textTheme.titleMedium),
              Text(donationStatus(item)),
              Text(DateFormatter.auditTime(item.createdAt) ??
                  AppStrings.donationUnknown),
              DonationAmount(
                  label: AppStrings.donationDeclared,
                  amount: item.declaredAmount),
              DonationAmount(
                  label: AppStrings.donationReceived,
                  direction: MoneyDirection.income,
                  amount: item.confirmedAmount),
              if (item.refundedAmount != null)
                DonationAmount(
                    label: AppStrings.donationRefund,
                    direction: MoneyDirection.expense,
                    amount: item.refundedAmount),
              OutlinedButton(
                onPressed: () => _open(AppRoutes.donationDetail(
                    widget.repository.clanId, item.id)),
                child: const Text(AppStrings.donationDetail),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.donationFinance)),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final receipts = controller.mine.where(_matches).toList();
              final count =
                  _mine ? receipts.length : controller.campaigns.length;
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSizes.medium),
                  itemCount:
                      controller.loading ? 3 : 3 + (count == 0 ? 1 : count),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return const Padding(
                        padding: EdgeInsets.only(bottom: AppSizes.medium),
                        child: HeritageHero(
                          title: AppStrings.donationFinance,
                          description: AppStrings.donationFinanceIntro,
                          illustrationLabel: AppStrings.templeIllustration,
                          minHeight: AppSizes.compactHeroHeight,
                        ),
                      );
                    }
                    if (index == 1) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!controller.loading) ...[
                            _overview(),
                            const SizedBox(height: AppSizes.small),
                            FilledButton.icon(
                              onPressed: controller.acceptingCampaigns.isEmpty
                                  ? null
                                  : _quickAdd,
                              icon: const Icon(Icons.add),
                              label: const Text(AppStrings.donationQuickAdd),
                            ),
                            if (controller.error == null &&
                                controller.acceptingCampaigns.isEmpty)
                              const Text(AppStrings.donationNoOpenCampaign),
                          ],
                          const SizedBox(height: AppSizes.gap),
                          if (controller.owner)
                            DonationManagementPanel(
                              onCreate: () => _open(
                                AppRoutes.campaignCreate(
                                  widget.repository.clanId,
                                  eventId: widget.eventId,
                                ),
                              ),
                              onFunds: () => _open(AppRoutes.fundAccounts(
                                  widget.repository.clanId)),
                              onTransactions: () => _open(
                                  AppRoutes.bankTransactions(
                                      widget.repository.clanId)),
                              onBank: () => _open(
                                  AppRoutes.bankHub(widget.repository.clanId)),
                              onLedger: () => _open(AppRoutes.donationLedger(
                                  widget.repository.clanId)),
                            ),
                          if (controller.ownerError != null)
                            TextButton(
                              onPressed: _refresh,
                              child: Text(
                                controller.ownerError == AppStrings.forbidden
                                    ? AppStrings.forbidden
                                    : AppStrings.permissionUnknown,
                              ),
                            ),
                        ],
                      );
                    }
                    if (controller.loading) return const LoadingView();
                    if (index == 2) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: AppSizes.medium),
                          HeritageSectionTitle(_mine
                              ? AppStrings.donationMine
                              : AppStrings.donationCampaigns),
                          const SizedBox(height: AppSizes.small),
                          Wrap(
                            spacing: AppSizes.small,
                            runSpacing: AppSizes.small,
                            children: [
                              ChoiceChip(
                                label: const Text(AppStrings.donationCampaigns),
                                selected: !_mine,
                                onSelected: (_) =>
                                    setState(() => _mine = false),
                              ),
                              ChoiceChip(
                                label: const Text(AppStrings.donationMine),
                                selected: _mine,
                                onSelected: (_) => setState(() => _mine = true),
                              ),
                            ],
                          ),
                          if (_mine) _filters(),
                          const SizedBox(height: AppSizes.gap),
                        ],
                      );
                    }
                    if (count == 0) {
                      final error =
                          _mine ? controller.personalError : controller.error;
                      return error == null
                          ? EmptyState(
                              message: _mine
                                  ? AppStrings.donationEmpty
                                  : AppStrings.campaignEmpty)
                          : ErrorRetryView(message: error, onRetry: _refresh);
                    }
                    if (_mine) return _receipt(receipts[index - 3]);
                    final item = controller.campaigns[index - 3];
                    return CampaignOverviewCard(
                      item: item,
                      onOpen: () => _open(AppRoutes.donationCampaign(
                          widget.repository.clanId, item.campaign.id)),
                    );
                  },
                ),
              );
            },
          ),
        ),
      );
}

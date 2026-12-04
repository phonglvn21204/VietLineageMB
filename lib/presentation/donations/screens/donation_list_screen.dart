import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../../../application/common/paged_controller.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/repositories/donation_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../widgets/donation_amount.dart';

class DonationListScreen extends StatefulWidget {
  const DonationListScreen({super.key, required this.repository, this.eventId});
  final DonationRepository repository;
  final int? eventId;

  @override
  State<DonationListScreen> createState() => _DonationListScreenState();
}

class _DonationListScreenState extends State<DonationListScreen> {
  late final PagedController<DonationCampaign> campaigns;
  late final PagedController<Donation> mine;
  bool _mine = false;

  @override
  void initState() {
    super.initState();
    campaigns = PagedController(widget.repository.campaigns)..start();
    mine = PagedController(widget.repository.mine);
  }

  @override
  void dispose() {
    campaigns.dispose();
    mine.dispose();
    super.dispose();
  }

  Future<void> _open(String route) async {
    await context.push<void>(route);
    if (mounted && widget.repository.sessionActive) {
      await campaigns.refresh();
      if (_mine) await mine.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final clanId = widget.repository.clanId;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.donationFinance)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSizes.medium),
              child: Wrap(spacing: AppSizes.small, children: [
                ChoiceChip(
                  label: const Text(AppStrings.donationCampaigns),
                  selected: !_mine,
                  onSelected: (_) => setState(() => _mine = false),
                ),
                ChoiceChip(
                  label: const Text(AppStrings.donationMine),
                  selected: _mine,
                  onSelected: (_) {
                    setState(() => _mine = true);
                    mine.start();
                  },
                ),
              ]),
            ),
            Expanded(
              child: _mine
                  ? PagedList<Donation>(
                      controller: mine,
                      emptyText: AppStrings.donationEmpty,
                      itemBuilder: (context, item) => Card(
                        child: ListTile(
                          title: Text(donationMoney(item.declaredAmount)),
                          subtitle: Text(donationStatus(item)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              _open(AppRoutes.donationDetail(clanId, item.id)),
                        ),
                      ),
                    )
                  : PagedList<DonationCampaign>(
                      controller: campaigns,
                      emptyText: AppStrings.campaignEmpty,
                      matches: (item) =>
                          widget.eventId == null ||
                          item.eventId == widget.eventId,
                      itemBuilder: (context, item) => Card(
                        child: ListTile(
                          title: Text(item.name ?? AppStrings.donationUnknown),
                          subtitle:
                              Text(AppStrings.campaignStatus(item.status)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _open(
                              AppRoutes.donationCampaign(clanId, item.id)),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

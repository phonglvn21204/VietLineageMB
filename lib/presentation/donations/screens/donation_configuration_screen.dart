import 'package:flutter/material.dart';
import '../../../application/donations/donation_configuration_controller.dart';
import '../../../domain/models/donation_configuration.dart';
import '../../../domain/repositories/donation_configuration_repository.dart';
import '../../../domain/repositories/event_feature_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/campaign_configuration_form.dart';
import '../widgets/fund_account_form.dart';

class DonationConfigurationScreen extends StatefulWidget {
  const DonationConfigurationScreen(
      {super.key,
      required this.repository,
      required this.events,
      this.fundOnly = false,
      this.campaignId,
      this.initialEventId});
  final DonationConfigurationRepository repository;
  final EventFeatureRepository events;
  final bool fundOnly;
  final int? campaignId, initialEventId;

  @override
  State<DonationConfigurationScreen> createState() =>
      _DonationConfigurationScreenState();
}

class _DonationConfigurationScreenState
    extends State<DonationConfigurationScreen> {
  late final controller = DonationConfigurationController(
      widget.repository, widget.events,
      campaignId: widget.campaignId, fundOnly: widget.fundOnly)
    ..open();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _fund([FundAccount? original]) async {
    final input = await showDialog<FundAccountInput>(
        context: context, builder: (_) => FundAccountForm(original: original));
    if (!mounted || input == null) return;
    final result = await controller.saveFund(input, original: original);
    if (result != null && mounted) await controller.open();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(widget.fundOnly
                ? AppStrings.fundManage
                : widget.campaignId == null
                    ? AppStrings.campaignCreate
                    : AppStrings.campaignEdit)),
        body: SafeArea(
            child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  if (controller.busy &&
                      (widget.fundOnly || !controller.owner)) {
                    return const LoadingView();
                  }
                  if (controller.error != null || !controller.owner) {
                    return ListView(
                        padding: const EdgeInsets.all(AppSizes.medium),
                        children: [
                          ErrorRetryView(
                              message: controller.error ?? AppStrings.forbidden,
                              onRetry: controller.open),
                          if (controller.blocked)
                            const Text(AppStrings.configReload),
                        ]);
                  }
                  if (!widget.fundOnly) {
                    return CampaignConfigurationForm(
                      key: ValueKey(controller.original?.version),
                      controller: controller,
                      initialEventId: widget.initialEventId,
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    itemCount: controller.funds.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(AppStrings.fundDeclared),
                              const Text(AppStrings.fundVersionNotice),
                              FilledButton(
                                  onPressed:
                                      controller.canSave ? () => _fund() : null,
                                  child: const Text(AppStrings.fundCreate)),
                              if (controller.funds.isEmpty)
                                const EmptyState(message: AppStrings.fundEmpty),
                            ]);
                      }
                      final item = controller.funds[index - 1];
                      return Card(
                          child: ListTile(
                        title: Text(item.holderName),
                        subtitle: Text([
                          item.bankSource,
                          item.accountNumber,
                          item.enabled
                              ? AppStrings.fundEnabled
                              : AppStrings.fundDisabled
                        ].join(' · ')),
                        trailing: IconButton(
                            tooltip: AppStrings.fundEdit,
                            icon: const Icon(Icons.edit_outlined),
                            onPressed:
                                controller.canSave ? () => _fund(item) : null),
                      ));
                    },
                  );
                })),
      );
}

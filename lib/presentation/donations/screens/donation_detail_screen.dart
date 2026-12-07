import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../../../application/donations/donation_detail_controller.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/repositories/donation_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/app_section.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../widgets/donation_amount.dart';
import '../widgets/payment_instructions.dart';
import '../widgets/sandbox_payment_form.dart';
import '../../../domain/repositories/donation_sandbox_repository.dart';

class DonationDetailScreen extends StatefulWidget {
  const DonationDetailScreen(
      {super.key,
      required this.repository,
      required this.id,
      this.targetIssueId});
  final DonationRepository repository;
  final int id;
  final int? targetIssueId;

  @override
  State<DonationDetailScreen> createState() => _DonationDetailScreenState();
}

class _DonationDetailScreenState extends State<DonationDetailScreen>
    with WidgetsBindingObserver {
  late final DonationDetailController controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    controller = DonationDetailController(widget.repository, widget.id,
        targetIssueId: widget.targetIssueId);
    WidgetsBinding.instance.addObserver(this);
    controller.open().then((_) {
      if (mounted) _startTimer();
    });
  }

  void _startTimer() {
    _timer?.cancel();
    if (!mounted ||
        !controller.canPoll ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted ||
          ModalRoute.of(context)?.isCurrent != true ||
          !controller.active ||
          controller.expired ||
          (!controller.busy && !controller.canPoll)) {
        _timer?.cancel();
        if (mounted) setState(() {});
        return;
      }
      if (controller.canPoll) unawaited(controller.refresh(automatic: true));
    });
  }

  Future<void> _check() async {
    await controller.refresh();
    if (mounted) _startTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    if (state == AppLifecycleState.resumed &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      unawaited(_check());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.donationDetail)),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final donation = controller.donation;
              if (donation == null) {
                return controller.busy
                    ? const LoadingView()
                    : ErrorRetryView(
                        message: controller.error ?? AppStrings.unknownError,
                        onRetry: controller.open);
              }
              return PagedList<DonationEntry>(
                controller: controller.history,
                emptyText: AppStrings.donationHistoryEmpty,
                header: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppSection(title: donationStatus(donation), children: [
                      DonationAmount(
                          label: AppStrings.donationDeclared,
                          amount: donation.declaredAmount),
                      DonationAmount(
                          label: AppStrings.donationReceived,
                          direction: MoneyDirection.income,
                          amount: donation.confirmedAmount),
                      DonationAmount(
                          label: AppStrings.donationRefund,
                          direction: MoneyDirection.expense,
                          amount: donation.refundedAmount),
                      DonationAmount(
                          label: AppStrings.donationReserved,
                          amount: donation.reservedRefundAmount),
                      if (donation.refundDue)
                        const Text(AppStrings.donationRefundDue),
                    ]),
                    if (donation.pending &&
                        controller.instructions != null &&
                        controller.error == null)
                      PaymentInstructions(
                          value: controller.instructions!,
                          expired: controller.expired),
                    if (donation.pending &&
                        donation.donorId == widget.repository.userId &&
                        controller.instructions != null &&
                        widget.repository is DonationSandboxRepository)
                      SandboxPaymentForm(
                        key: ValueKey((
                          donation.clanId,
                          donation.id,
                          widget.repository.userId
                        )),
                        repository: widget.repository,
                        donationId: donation.id,
                        version: donation.version,
                        amount: controller.instructions!.amount ?? donation.declaredAmount,
                        expired: controller.expired,
                        unavailable: controller.error != null,
                        onCheck: _check,
                      ),
                    if (donation.pending)
                      const Text(AppStrings.donationPendingNotice),
                    if (donation.origin == 'MVP_RECORDED')
                      OutlinedButton(
                        onPressed: controller.busy
                            ? null
                            : () async {
                                await context.push<void>(
                                    AppRoutes.donationOperations(
                                        donation.clanId, donation.id));
                                if (mounted) await _check();
                              },
                        child: const Text(AppStrings.refundManagement),
                      ),
                    if (controller.error != null) Text(controller.error!),
                    OutlinedButton(
                      onPressed: controller.busy ? null : _check,
                      child: const Text(AppStrings.donationCheck),
                    ),
                    if (controller.busy) const LoadingView(),
                    const SizedBox(height: AppSizes.gap),
                    Text(AppStrings.donationHistory,
                        style: Theme.of(context).textTheme.titleLarge),
                  ],
                ),
                itemBuilder: (context, entry) => Card(
                  child: ListTile(
                    title: Text(AppStrings.donationEntryKind(entry.kind)),
                    subtitle: Text([
                      if (entry.amount != null) donationMoney(entry.amount),
                      if (entry.recordedAt != null)
                        DateFormatter.eventTime(entry.recordedAt) ??
                            entry.recordedAt!,
                      if (entry.reason != null) entry.reason!,
                    ].join(' · ')),
                  ),
                ),
              );
            },
          ),
        ),
      );
}

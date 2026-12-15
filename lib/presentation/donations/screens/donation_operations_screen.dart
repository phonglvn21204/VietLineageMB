import 'package:flutter/material.dart';
import '../../../application/donations/donation_operations_controller.dart';
import '../../../domain/models/donation_operation.dart';
import '../../../domain/models/donation.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../domain/models/donation_proof.dart';
import '../../../application/donations/donation_proof_controller.dart';
import '../widgets/donation_proof_picker.dart';
import '../../../domain/repositories/donation_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../widgets/donation_amount.dart';
import '../widgets/donation_operation_dialog.dart';
import '../widgets/donation_sandbox_panel.dart';
import '../widgets/refund_receipt_panel.dart';
import '../../../domain/repositories/refund_receipt_repository.dart';

class DonationOperationsScreen extends StatefulWidget {
  const DonationOperationsScreen(
      {super.key,
      required this.repository,
      required this.id,
      this.targetRefundId});
  final DonationRepository repository;
  final int id;
  final int? targetRefundId;
  @override
  State<DonationOperationsScreen> createState() =>
      _DonationOperationsScreenState();
}

class _DonationOperationsScreenState extends State<DonationOperationsScreen> {
  late final controller = DonationOperationsController(
      widget.repository, widget.id,
      targetRefundId: widget.targetRefundId)
    ..open();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _send(DonationOperation action, [RefundRequest? child]) async {
    final donation = controller.donation;
    if (donation == null || !controller.allows(action, child)) return;
    final input = await showDialog<DonationOperationInput>(
        context: context,
        builder: (_) => DonationOperationDialog(
            action: action,
            donation: donation,
            child: child,
            repository: widget.repository));
    if (!mounted ||
        !identical(controller.donation, donation) ||
        input == null) {
      return;
    }
    await controller.send(input);
  }

  Future<void> _receipt() async {
    final donation = controller.donation;
    if (donation == null ||
        !controller.donor ||
        !donation.pending ||
        controller.busy ||
        controller.uncertain ||
        controller.sandboxUncertain) {
      return;
    }
    final proof = DonationProofController(
        widget.repository, donation, DonationProofPurpose.receipt);
    try {
      await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
                title: const Text(AppStrings.proofReceipt),
                content: SingleChildScrollView(
                    child: DonationProofPicker(controller: proof)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(AppStrings.cancel))
                ],
              ));
    } finally {
      proof.dispose();
    }
    if (mounted && controller.active) await controller.open();
  }

  Future<void> _sandbox([RefundRequest? request]) async {
    await showDonationSandbox(context,
        payment: request == null,
        load: () => controller.sandboxState(request),
        send: (input) => controller.simulateSandbox(input, request),
        retry: () => controller.sandboxRetryFor(request),
        initial: controller.sandboxPendingInput(request));
    if (mounted && controller.active && !controller.uncertain) {
      await controller.open();
    }
  }

  Future<void> _transfers(RefundRequest request) async {
    await showDialog<void>(
        context: context,
        builder: (context) => _RefundTransfersDialog(
            load: () => controller.completedTransfers(request),
            repository: widget.repository,
            donationId: widget.id,
            requestId: request.id));
  }

  Widget _action(DonationOperation action, [RefundRequest? child]) =>
      OutlinedButton(
          onPressed: controller.allows(action, child)
              ? () => _send(action, child)
              : null,
          child: Text(AppStrings.donationOperation(action.name)));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.refundManagement)),
        body: SafeArea(
            child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  final donation = controller.donation;
                  if (donation == null) {
                    return controller.busy
                        ? const LoadingView()
                        : ErrorRetryView(
                            message:
                                controller.error ?? AppStrings.unknownError,
                            onRetry: controller.open);
                  }
                  return PagedList<RefundRequest>(
                    controller: controller.refunds,
                    emptyText: AppStrings.refundEmpty,
                    header: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(donationStatus(donation),
                              style: Theme.of(context).textTheme.titleLarge),
                          const Text(AppStrings.refundNotTransfer),
                          DonationAmount(
                              label: AppStrings.donationReceived,
                              amount: donation.confirmedAmount),
                          DonationAmount(
                              label: AppStrings.donationRefund,
                              amount: donation.refundedAmount),
                          DonationAmount(
                              label: AppStrings.donationReserved,
                              amount: donation.reservedRefundAmount),
                          if (controller.sandboxUncertain)
                            const Text(AppStrings.donationUncertain),
                          if (controller.sandboxPaymentEnabled &&
                              controller.donor &&
                              (donation.pending ||
                                  controller.sandboxRetryFor(null)))
                            OutlinedButton(
                                onPressed:
                                    controller.busy || controller.uncertain
                                        ? null
                                        : () => _sandbox(),
                                child: const Text(AppStrings.sandboxPayment)),
                          if (controller.ownerError != null)
                            Text(controller.ownerError == AppStrings.forbidden
                                ? AppStrings.forbidden
                                : AppStrings.permissionUnknown),
                          if (controller.donor && availableRefund(donation) > 0)
                            _action(DonationOperation.requestRefund),
                          if (controller.donor && donation.pending)
                            OutlinedButton(
                                onPressed: controller.busy ||
                                        controller.uncertain ||
                                        controller.sandboxUncertain
                                    ? null
                                    : _receipt,
                                child: const Text(AppStrings.proofReceipt)),
                          if (controller.owner && donation.pending) ...[
                            _action(DonationOperation.confirmClaim),
                            _action(DonationOperation.rejectClaim),
                          ],
                          if (donation.origin == 'MVP_RECORDED')
                            _action(DonationOperation.openIssue),
                          if (controller.error != null) Text(controller.error!),
                          if (controller.uncertain)
                            FilledButton(
                                onPressed:
                                    controller.busy ? null : controller.retry,
                                child: const Text(AppStrings.donationReplay))
                          else
                            OutlinedButton(
                                onPressed:
                                    controller.busy ? null : controller.open,
                                child: const Text(AppStrings.donationCheck)),
                          if (controller.busy) const LoadingView(),
                        ]),
                    itemBuilder: (context, item) => Card(
                        child: Padding(
                      padding: const EdgeInsets.all(AppSizes.medium),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(AppStrings.refundStatus(item.status),
                                style: Theme.of(context).textTheme.titleMedium),
                            DonationAmount(
                                label: AppStrings.refundRequested,
                                amount: item.requested),
                            DonationAmount(
                                label: AppStrings.refundApproved,
                                amount: item.approved),
                            DonationAmount(
                                label: AppStrings.donationRefund,
                                amount: item.completed),
                            DonationAmount(
                                label: AppStrings.refundReleased,
                                amount: item.released),
                            DonationAmount(
                                label: AppStrings.donationReserved,
                                amount: item.outstanding),
                            if (item.bankCode != null) Text(item.bankCode!),
                            if (item.accountNumber != null)
                              Text(item.accountNumber!),
                            if (item.holderName != null) Text(item.holderName!),
                            if (item.requestReason != null)
                              Text(item.requestReason!),
                            if (item.decisionReason != null)
                              Text(item.decisionReason!),
                            OutlinedButton(
                                onPressed: controller.busy
                                    ? null
                                    : () => _transfers(item),
                                child: const Text(AppStrings.refundTransfers)),
                            if (controller.sandboxEnabled && controller.owner)
                              OutlinedButton(
                                  onPressed:
                                      controller.busy || controller.uncertain
                                          ? null
                                          : () => _sandbox(item),
                                  child: const Text(AppStrings.sandboxRefund)),
                            if (item.waiting && controller.donor)
                              _action(DonationOperation.withdrawRefund, item),
                            if (item.waiting && controller.owner) ...[
                              _action(DonationOperation.approveRefund, item),
                              _action(DonationOperation.rejectRefund, item),
                            ],
                            if (item.reserved && controller.owner) ...[
                              if (!controller.manualRefundAllowed(item))
                                const Text(AppStrings.sandboxRefundBlocked),
                              _action(DonationOperation.recordRefund, item),
                              _action(DonationOperation.releaseRefund, item),
                            ],
                          ]),
                    )),
                  );
                })),
      );
}

class _RefundTransfersDialog extends StatefulWidget {
  const _RefundTransfersDialog(
      {required this.load,
      required this.repository,
      required this.donationId,
      required this.requestId});
  final Future<List<DonationEntry>> Function() load;
  final DonationRepository repository;
  final int donationId, requestId;

  @override
  State<_RefundTransfersDialog> createState() => _RefundTransfersDialogState();
}

class _RefundTransfersDialogState extends State<_RefundTransfersDialog> {
  late var _future = widget.load();

  void _reload() {
    setState(() {
      _future = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text(AppStrings.refundTransfers),
          content: SizedBox(
              width: double.maxFinite,
              child: FutureBuilder<List<DonationEntry>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LoadingView();
                    }
                    if (snapshot.hasError) {
                      return ErrorRetryView(
                          message: displayError(snapshot.error!),
                          onRetry: _reload);
                    }
                    final rows = snapshot.data!;
                    return ListView(shrinkWrap: true, children: [
                      if (rows.isEmpty)
                        const EmptyState(message: AppStrings.refundNoTransfers),
                      for (final row in rows)
                        Card(
                            child: Padding(
                                padding: const EdgeInsets.all(AppSizes.medium),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(AppStrings.optionId(row.id)),
                                      const Text(
                                          AppStrings.refundRecordedTransfer),
                                      DonationAmount(
                                          label: AppStrings.donationRefund,
                                          amount: row.amount),
                                      if (DateFormatter.eventTime(
                                              row.recordedAt) !=
                                          null)
                                        Text(DateFormatter.eventTime(
                                            row.recordedAt)!),
                                      if (row.actorName != null)
                                        Text(row.actorName!),
                                      if (row.reason != null) Text(row.reason!),
                                      if (row.kind == 'SANDBOX_REFUND')
                                        const Text(
                                            AppStrings.financeSandboxLabel),
                                      if (widget.repository
                                          is RefundReceiptRepository)
                                        RefundReceiptPanel(
                                          key: ValueKey(row.id),
                                          repository: widget.repository,
                                          receipts: widget.repository
                                              as RefundReceiptRepository,
                                          donationId: widget.donationId,
                                          requestId: widget.requestId,
                                          transferId: row.id,
                                        ),
                                    ])))
                    ]);
                  })),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(AppStrings.cancel))
          ]);
}

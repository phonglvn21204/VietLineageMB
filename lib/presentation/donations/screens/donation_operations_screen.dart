import 'package:flutter/material.dart';
import '../../../application/donations/donation_operations_controller.dart';
import '../../../domain/models/donation_operation.dart';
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

class DonationOperationsScreen extends StatefulWidget {
  const DonationOperationsScreen(
      {super.key, required this.repository, required this.id});
  final DonationRepository repository;
  final int id;
  @override
  State<DonationOperationsScreen> createState() =>
      _DonationOperationsScreenState();
}

class _DonationOperationsScreenState extends State<DonationOperationsScreen> {
  late final controller =
      DonationOperationsController(widget.repository, widget.id)..open();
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
        controller.uncertain) {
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
                          if (controller.ownerError != null)
                            const Text(AppStrings.permissionUnknown),
                          if (controller.donor && availableRefund(donation) > 0)
                            _action(DonationOperation.requestRefund),
                          if (controller.donor && donation.pending)
                            OutlinedButton(
                                onPressed:
                                    controller.busy || controller.uncertain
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
                            if (item.waiting && controller.donor)
                              _action(DonationOperation.withdrawRefund, item),
                            if (item.waiting && controller.owner) ...[
                              _action(DonationOperation.approveRefund, item),
                              _action(DonationOperation.rejectRefund, item),
                            ],
                            if (item.reserved && controller.owner) ...[
                              _action(DonationOperation.recordRefund, item),
                              _action(DonationOperation.releaseRefund, item),
                            ],
                          ]),
                    )),
                  );
                })),
      );
}

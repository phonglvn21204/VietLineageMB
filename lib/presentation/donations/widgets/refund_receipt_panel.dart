import 'package:flutter/material.dart';
import '../../../application/donations/refund_receipt_controller.dart';
import '../../../domain/models/refund_receipt.dart';
import '../../../domain/repositories/donation_repository.dart';
import '../../../domain/repositories/refund_receipt_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class RefundReceiptPanel extends StatefulWidget {
  const RefundReceiptPanel({
    super.key,
    required this.repository,
    required this.receipts,
    required this.donationId,
    required this.requestId,
    required this.transferId,
  });

  final DonationRepository repository;
  final RefundReceiptRepository receipts;
  final int donationId, requestId, transferId;

  @override
  State<RefundReceiptPanel> createState() => _RefundReceiptPanelState();
}

class _RefundReceiptPanelState extends State<RefundReceiptPanel> {
  late final _controller = RefundReceiptController(
      widget.repository, widget.receipts, widget.donationId,
      widget.requestId, widget.transferId)..load();
  final _reason = TextEditingController();
  RefundReceiptState? _selected;

  @override
  void dispose() {
    _controller.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final value = _controller.value;
        final note = _reason.text.trim();
        final selected = _selected;
        final canSubmit = selected != null &&
            value?.allowed.contains(selected) == true &&
            (selected == RefundReceiptState.received ||
                (note.isNotEmpty && note.length <= 2000 &&
                    !RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(note)));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSizes.medium),
            Text(AppStrings.refundReceiptTitle,
                style: Theme.of(context).textTheme.titleSmall),
            if (_controller.busy) const LoadingView(),
            if (_controller.error != null) Text(_controller.error!),
            if (value != null) ...[
              Text(AppStrings.refundReceiptState(value.state.code)),
              if (value.sandbox) const Text(AppStrings.financeSandboxLabel),
              for (final state in value.allowed)
                OutlinedButton(
                  onPressed: _controller.busy || _controller.uncertain
                      ? null
                      : () => setState(() {
                            _selected = state;
                            _reason.clear();
                          }),
                  child: Text(AppStrings.refundReceiptAction(state.code)),
                ),
              if (selected != null &&
                  value.allowed.contains(selected) &&
                  !_controller.uncertain) ...[
                if (selected == RefundReceiptState.received)
                  const Text(AppStrings.refundReceiptCheck)
                else
                  TextField(
                    controller: _reason,
                    enabled: !_controller.busy,
                    maxLines: 2,
                    maxLength: 2000,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                        labelText: AppStrings.refundReceiptReason),
                  ),
                if (selected == RefundReceiptState.notReceived)
                  const Text(AppStrings.refundReceiptProofPending),
                FilledButton(
                  onPressed: !canSubmit || _controller.busy
                      ? null
                      : () async {
                          await _controller.send(selected, note);
                          if (mounted && !_controller.uncertain &&
                              _controller.error == null) {
                            setState(() {
                              _selected = null;
                              _reason.clear();
                            });
                          }
                        },
                  child: const Text(AppStrings.refundReceiptSend),
                ),
              ],
              if (value.history.isNotEmpty)
                ExpansionTile(
                  title: const Text(AppStrings.refundReceiptHistory),
                  children: [
                    for (final event in value.history)
                      ListTile(
                        title: Text(AppStrings.refundReceiptState(event.state.code)),
                        subtitle: Text([
                          AppStrings.refundReceiptTime(event.recordedAt),
                          if (event.reason != null) event.reason!,
                        ].join('\n')),
                      )
                  ],
                ),
            ],
            if (_controller.uncertain)
              OutlinedButton(
                  onPressed: _controller.busy ? null : _controller.retry,
                  child: const Text(AppStrings.donationReplay)),
            OutlinedButton(
                onPressed: _controller.busy ? null : _controller.load,
                child: const Text(AppStrings.donationCheck)),
          ],
        );
      });
}

import 'package:flutter/material.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/models/donation_sandbox.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import 'donation_amount.dart';

Future<void> showDonationSandbox(BuildContext context,
        {required bool payment,
        required Future<SandboxState> Function() load,
        required Future<void> Function(String) send,
        required bool Function() retry,
        String? initial}) =>
    showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => Dialog.fullscreen(
            child: _SandboxPanel(
                payment: payment,
                load: load,
                send: send,
                retry: retry,
                initial: initial)));

class _SandboxPanel extends StatefulWidget {
  const _SandboxPanel(
      {required this.payment,
      required this.load,
      required this.send,
      required this.retry,
      this.initial});
  final bool payment;
  final Future<SandboxState> Function() load;
  final Future<void> Function(String) send;
  final bool Function() retry;
  final String? initial;

  @override
  State<_SandboxPanel> createState() => _SandboxPanelState();
}

class _SandboxPanelState extends State<_SandboxPanel> {
  late var _future = widget.load();

  void _reload() {
    setState(() {
      _future = widget.load();
    });
  }

  late final _input = TextEditingController(text: widget.initial ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send(SandboxState state) async {
    if (_busy) return;
    final text = widget.payment ? '' : _input.text.trim();
    final amount = DonationInput.parseAmount(text);
    if (!widget.retry() &&
        !widget.payment &&
        (amount == null || amount > (state.maxAmount ?? 0))) {
      setState(() => _error = AppStrings.badRequest);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.send(text);
    } catch (cause) {
      if (mounted) setState(() => _error = displayError(cause));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _future = widget.load();
        });
      }
    }
  }

  Widget _content(SandboxState state) {
    final canSend = state.enabled &&
        (widget.retry() ||
            (widget.payment
                ? state.paymentReady
                : state.refundReady && (state.maxAmount ?? 0) > 0));
    return ListView(padding: const EdgeInsets.all(AppSizes.medium), children: [
      if (widget.payment) const Text(AppStrings.sandboxBadge),
      Text(widget.payment
          ? AppStrings.sandboxNotice
          : AppStrings.sandboxRefundNotice),
      if (!state.enabled) const Text(AppStrings.sandboxUnavailable),
      for (final attempt in state.attempts)
        Card(
            child: Padding(
                padding: const EdgeInsets.all(AppSizes.medium),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(AppStrings.optionId(attempt.id)),
                      Text(AppStrings.sandboxStatus(attempt.status)),
                      DonationAmount(
                          label: AppStrings.donationAmountVnd,
                          amount: attempt.amount),
                      if (attempt.reference != null) Text(attempt.reference!),
                      if (DateFormatter.eventTime(attempt.issuedAt) != null)
                        Text(DateFormatter.eventTime(attempt.issuedAt)!),
                    ]))),
      if (!widget.payment && state.maxAmount != null)
        DonationAmount(
            label: AppStrings.donationReserved, amount: state.maxAmount),
      if (canSend) ...[
        if (!widget.payment)
          TextField(
              controller: _input,
              enabled: !_busy && !widget.retry(),
              keyboardType: TextInputType.number,
              maxLength: 12,
              decoration: const InputDecoration(
                  labelText: AppStrings.donationAmountVnd)),
        FilledButton(
            onPressed: _busy ? null : () => _send(state),
            child: Text(widget.retry()
                ? AppStrings.donationReplay
                : widget.payment
                    ? AppStrings.sandboxQuickSubmit
                    : AppStrings.sandboxConfirm)),
      ],
      if (widget.payment) const Text(AppStrings.sandboxQuickHint),
      if (_busy) const LoadingView(),
      if (_error != null) Text(_error!),
      OutlinedButton(
          onPressed: _busy ? null : _reload,
          child: const Text(AppStrings.donationCheck))
    ]);
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_busy,
      child: Scaffold(
          appBar: AppBar(
              title: Text(widget.payment
                  ? AppStrings.sandboxPayment
                  : AppStrings.sandboxRefund),
              leading: IconButton(
                  tooltip: AppStrings.cancel,
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close))),
          body: SafeArea(
              child: FutureBuilder<SandboxState>(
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
                    return _content(snapshot.data!);
                  }))));
}

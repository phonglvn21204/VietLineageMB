import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../application/donations/donation_operations_controller.dart';
import '../../../domain/models/donation_sandbox.dart';
import '../../../domain/repositories/donation_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/app_section.dart';

/// Inline donor-only entry point; the repository remains the authority for
/// environment, version and idempotency. No simulated balance changes here.
class SandboxPaymentForm extends StatefulWidget {
  const SandboxPaymentForm({
    super.key,
    required this.repository,
    required this.donationId,
    required this.version,
    required this.expired,
    required this.unavailable,
    required this.onCheck,
  });

  final DonationRepository repository;
  final int donationId, version;
  final bool expired, unavailable;
  final Future<void> Function() onCheck;

  @override
  State<SandboxPaymentForm> createState() => _SandboxPaymentFormState();
}

class _SandboxPaymentFormState extends State<SandboxPaymentForm> {
  late final _controller = DonationOperationsController(
      widget.repository, widget.donationId,
      paymentOnly: true);
  final _sender = TextEditingController();
  SandboxState? _state;
  bool _busy = false, _submitted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SandboxPaymentForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.version != widget.version && !_busy) {
      _load();
    }
  }

  Future<void> _load({bool checkDonation = false}) async {
    if (_busy || !_controller.active) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (checkDonation) await widget.onCheck();
      final state = await _controller.sandboxState();
      if (mounted && _controller.active) {
        setState(() => _state = state);
      }
    } catch (cause) {
      if (mounted && _controller.active) {
        setState(() {
          _state = null;
          _error = displayError(cause);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_busy ||
        _submitted ||
        !_controller.active ||
        widget.expired ||
        widget.unavailable ||
        _state?.paymentReady != true ||
        _error != null ||
        _controller.donation?.version != widget.version) {
      return;
    }
    final sender = _sender.text.trim();
    if (!RegExp(r'^[0-9]{6,32}$').hasMatch(sender)) {
      setState(() => _error = AppStrings.sandboxSenderInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      // Like Web, a lost response does not prove the transfer was not sent.
      // Never automatically issue a second mutation from this form.
      _submitted = true;
    });
    String? problem;
    try {
      await _controller.simulateSandbox(sender);
    } catch (cause) {
      problem = displayError(cause);
    }
    if (!mounted || !_controller.active) return;
    _sender.clear();
    try {
      final state = await _controller.sandboxState();
      if (mounted && _controller.active) {
        setState(() => _state = state);
      }
      await widget.onCheck();
    } catch (cause) {
      problem ??= displayError(cause);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = problem;
        });
      }
    }
  }

  @override
  void dispose() {
    _sender.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    if (!_controller.active || state?.enabled == false) {
      return const SizedBox.shrink();
    }
    if (state == null && _error == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSizes.small),
        child: Text(AppStrings.sandboxChecking),
      );
    }
    final attempt = state?.attempts.firstOrNull;
    final blocked = _submitted || attempt != null;
    final stale = _controller.donation?.version != widget.version;
    return AppSection(
      title: AppStrings.sandboxQuickPayment,
      children: [
        const Text(AppStrings.sandboxNotice),
        const SizedBox(height: AppSizes.gap),
        if (attempt != null) Text(AppStrings.sandboxStatus(attempt.status)),
        if (blocked)
          const Text(AppStrings.sandboxAwaiting)
        else if (widget.expired)
          const Text(AppStrings.sandboxExpired)
        else if (stale)
          const Text(AppStrings.donationReviewVersion)
        else if (state?.paymentReady == true) ...[
          TextField(
            controller: _sender,
            enabled: !_busy && !widget.unavailable,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 32,
            autocorrect: false,
            enableSuggestions: false,
            decoration:
                const InputDecoration(labelText: AppStrings.sandboxSender),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const Text(AppStrings.sandboxQuickHint),
          const SizedBox(height: AppSizes.gap),
          FilledButton(
            onPressed:
                _busy || widget.unavailable || _error != null ? null : _submit,
            child: const Text(AppStrings.sandboxQuickSubmit),
          ),
        ] else if (!_busy)
          const Text(AppStrings.sandboxUnavailable),
        if (_error case final message?)
          Text(message,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (_busy) const LinearProgressIndicator(),
        if (blocked || stale || _error != null || state?.paymentReady != true)
          OutlinedButton(
            onPressed: _busy ? null : () => _load(checkDonation: true),
            child: const Text(AppStrings.sandboxCheckStatus),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../domain/models/donation_proof.dart';
import '../../../domain/models/private_photo.dart';
import '../../../domain/failure.dart';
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
  late final _controller = RefundReceiptController(widget.repository,
      widget.receipts, widget.donationId, widget.requestId, widget.transferId)
    ..load();
  final _reason = TextEditingController();
  RefundReceiptState? _selected;
  PrivatePhoto? _photo;
  DonationProofTicket? _ticket;
  int? _proofId;
  bool _proofBusy = false, _reserveAttempted = false, _uploaded = false;
  String? _proofError;

  void _clearProof() {
    _photo = null;
    _ticket = null;
    _proofId = null;
    _reserveAttempted = false;
    _uploaded = false;
    _proofError = null;
  }

  Future<void> _pick() async {
    if (_proofBusy || _reserveAttempted) return;
    setState(() {
      _proofBusy = true;
      _proofError = null;
    });
    try {
      final image = await ImagePicker()
          .pickImage(source: ImageSource.gallery, requestFullMetadata: false);
      if (!mounted || !_controller.active || image == null) return;
      if (await image.length() > 5242880) {
        throw const AppFailure(AppStrings.proofInvalidImage);
      }
      final photo =
          PrivatePhoto.parse(await image.readAsBytes(), maxBytes: 5242880);
      if (photo == null) throw const AppFailure(AppStrings.proofInvalidImage);
      if (mounted && _controller.active) setState(() => _photo = photo);
    } catch (error) {
      if (mounted) setState(() => _proofError = displayError(error));
    } finally {
      if (mounted) setState(() => _proofBusy = false);
    }
  }

  Future<void> _upload() async {
    final photo = _photo;
    if (_proofBusy ||
        photo == null ||
        _proofId != null ||
        (_reserveAttempted && _ticket == null)) {
      return;
    }
    setState(() {
      _proofBusy = true;
      _proofError = null;
    });
    try {
      if (_ticket == null) {
        _reserveAttempted = true;
        _ticket = await widget.receipts
            .reserveRefundDispute(widget.donationId, widget.transferId, photo);
      }
      if (!mounted || !_controller.active) return;
      if (!_uploaded) {
        await widget.repository.uploadProof(_ticket!, photo);
        _uploaded = true;
      }
      if (!mounted || !_controller.active) return;
      final id = await widget.receipts
          .finalizeRefundDispute(widget.transferId, _ticket!, photo);
      if (mounted && _controller.active) setState(() => _proofId = id);
    } catch (error) {
      if (mounted) setState(() => _proofError = displayError(error));
    } finally {
      if (mounted) setState(() => _proofBusy = false);
    }
  }

  Future<void> _view(int id) async {
    if (_proofBusy) return;
    setState(() {
      _proofBusy = true;
      _proofError = null;
    });
    try {
      final file = await widget.receipts
          .downloadRefundDispute(widget.donationId, widget.transferId, id);
      if (mounted &&
          _controller.active &&
          file.fresh &&
          await launchUrl(file.url, mode: LaunchMode.externalApplication)) {
        return;
      }
      if (mounted) setState(() => _proofError = AppStrings.mediaUnavailable);
    } catch (error) {
      if (mounted) setState(() => _proofError = displayError(error));
    } finally {
      if (mounted) setState(() => _proofBusy = false);
    }
  }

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
        final canSubmit = !_proofBusy &&
            selected != null &&
            (selected != RefundReceiptState.notReceived ||
                _photo == null ||
                _proofId != null) &&
            value?.allowed.contains(selected) == true &&
            (selected == RefundReceiptState.received ||
                (note.isNotEmpty &&
                    note.length <= 2000 &&
                    !RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(note)));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSizes.medium),
            Text(AppStrings.refundReceiptTitle,
                style: Theme.of(context).textTheme.titleSmall),
            if (_controller.busy || _proofBusy) const LoadingView(),
            if (_proofError != null) Text(_proofError!),
            if (_controller.error != null) Text(_controller.error!),
            if (value != null) ...[
              Text(AppStrings.refundReceiptState(value.state.code)),
              if (value.sandbox) const Text(AppStrings.financeSandboxLabel),
              for (final state in value.allowed)
                OutlinedButton(
                  onPressed:
                      _controller.busy || _controller.uncertain || _proofBusy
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
                if (selected == RefundReceiptState.notReceived) ...[
                  const Text(AppStrings.proofPrivacy),
                  if (_proofId != null)
                    Text(AppStrings.proofVerified(_proofId!)),
                  if (_proofId == null) ...[
                    OutlinedButton(
                        onPressed:
                            _proofBusy || _reserveAttempted ? null : _pick,
                        child: Text(_photo == null
                            ? AppStrings.mediaChoosePhoto
                            : AppStrings.proofSelected)),
                    FilledButton(
                        onPressed: _proofBusy ||
                                _photo == null ||
                                (_reserveAttempted && _ticket == null)
                            ? null
                            : _upload,
                        child: const Text(AppStrings.proofUpload)),
                    if (_reserveAttempted && _ticket == null && !_proofBusy)
                      const Text(AppStrings.proofUncertain),
                  ],
                  if (_photo != null)
                    OutlinedButton(
                        onPressed: _proofBusy || _controller.busy
                            ? null
                            : () => setState(_clearProof),
                        child: const Text('Bỏ ảnh minh chứng')),
                ],
                FilledButton(
                  onPressed: !canSubmit || _controller.busy
                      ? null
                      : () async {
                          await _controller.send(selected, note,
                              proofId:
                                  selected == RefundReceiptState.notReceived
                                      ? _proofId
                                      : null);
                          if (mounted &&
                              !_controller.uncertain &&
                              _controller.error == null) {
                            setState(() {
                              _selected = null;
                              _reason.clear();
                              _clearProof();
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
                        title: Text(
                            AppStrings.refundReceiptState(event.state.code)),
                        trailing: event.proofId == null
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.image_outlined),
                                tooltip: AppStrings.proofView,
                                onPressed: _proofBusy
                                    ? null
                                    : () => _view(event.proofId!)),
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

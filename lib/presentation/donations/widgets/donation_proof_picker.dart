import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../application/donations/donation_proof_controller.dart';
import '../../../domain/models/donation_proof.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class DonationProofPicker extends StatefulWidget {
  const DonationProofPicker(
      {super.key, required this.controller, this.onVerified});
  final DonationProofController controller;
  final ValueChanged<DonationProof>? onVerified;

  @override
  State<DonationProofPicker> createState() => _DonationProofPickerState();
}

class _DonationProofPickerState extends State<DonationProofPicker> {
  bool _picking = false;
  String? _error;

  Future<void> _pick() async {
    if (_picking || !widget.controller.canChoose) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final image = await ImagePicker()
          .pickImage(source: ImageSource.gallery, requestFullMetadata: false);
      if (image == null || !mounted) return;
      if (await image.length() > 5242880) {
        if (mounted) setState(() => _error = AppStrings.proofInvalidImage);
        return;
      }
      final bytes = await image.readAsBytes();
      if (mounted) widget.controller.choose(bytes);
    } catch (_) {
      if (mounted) setState(() => _error = AppStrings.proofInvalidImage);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _send() async {
    await widget.controller.send();
    final proof = widget.controller.proof;
    if (mounted && proof != null) widget.onVerified?.call(proof);
  }

  Future<void> _download() async {
    final url = await widget.controller.download();
    if (!mounted || url == null) return;
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) setState(() => _error = AppStrings.mediaUnavailable);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(AppStrings.proofPrivacy),
              if (controller.proof != null) ...[
                Text(AppStrings.proofVerified(controller.proof!.id)),
                OutlinedButton(
                    onPressed: controller.busy ? null : _download,
                    child: const Text(AppStrings.proofView)),
              ] else ...[
                OutlinedButton(
                    onPressed: controller.canChoose && !_picking ? _pick : null,
                    child: Text(controller.photo == null
                        ? AppStrings.mediaChoosePhoto
                        : AppStrings.proofSelected)),
                FilledButton(
                    onPressed: controller.canSend ? _send : null,
                    child: const Text(AppStrings.proofUpload)),
              ],
              if (controller.busy || _picking) const LoadingView(),
              if (controller.error != null) Text(controller.error!),
              if (_error != null) Text(_error!),
              if (controller.reserveAttempted &&
                  controller.ticket == null &&
                  controller.proof == null &&
                  !controller.busy)
                const Text(AppStrings.proofUncertain),
            ]);
      });
}

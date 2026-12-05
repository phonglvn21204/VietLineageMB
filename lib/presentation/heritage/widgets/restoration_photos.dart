import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class RestorationPhotos extends StatefulWidget {
  const RestorationPhotos({
    super.key,
    required this.requestId,
    required this.original,
    required this.result,
    required this.onOriginalRetry,
    required this.onResultRetry,
  });

  final int requestId;
  final Future<Uint8List>? original;
  final Future<Uint8List>? result;
  final VoidCallback onOriginalRetry;
  final VoidCallback onResultRetry;

  @override
  State<RestorationPhotos> createState() => _RestorationPhotosState();
}

class _RestorationPhotosState extends State<RestorationPhotos> {
  static const _documents = MethodChannel('vietlineage/restoration_documents');
  double _position = .5;
  bool _saving = false;

  Future<void> _save(Uint8List bytes, {required bool original}) async {
    if (_saving) return;
    final jpeg = bytes.length > 2 && bytes[0] == 255 && bytes[1] == 216;
    final extension = jpeg ? 'jpg' : 'png';
    final prefix = original ? 'anh-goc' : 'phuc-hoi';
    setState(() => _saving = true);
    try {
      final saved = await _documents.invokeMethod<bool>('saveImage', {
        'bytes': bytes,
        'mimeType': jpeg ? 'image/jpeg' : 'image/png',
        'name': '$prefix-${widget.requestId}.$extension',
      });
      if (saved == true && mounted) _show(AppStrings.restorationSaved);
    } on PlatformException {
      if (mounted) _show(AppStrings.restorationSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _show(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Widget _photo(Uint8List bytes, String label) => Image.memory(
        bytes,
        fit: BoxFit.contain,
        semanticLabel: label,
        errorBuilder: (_, __, ___) =>
            const Center(child: Text(AppStrings.mediaUnavailable)),
      );

  Widget _saveButton(Uint8List bytes, {required bool original}) =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? OutlinedButton(
              onPressed:
                  _saving ? null : () => _save(bytes, original: original),
              child: Text(original
                  ? AppStrings.restorationSaveOriginal
                  : AppStrings.restorationSaveResult),
            )
          : const SizedBox.shrink();

  Widget _preview(AsyncSnapshot<Uint8List> snapshot, VoidCallback retry,
      {required bool original}) {
    if (snapshot.connectionState == ConnectionState.none) {
      return const SizedBox.shrink();
    }
    if (snapshot.connectionState != ConnectionState.done) {
      return const LoadingView();
    }
    if (snapshot.hasError) {
      return ErrorRetryView(
          message: displayError(snapshot.error!), onRetry: retry);
    }
    final bytes = snapshot.requireData;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: InteractiveViewer(
            child: _photo(
                bytes,
                original
                    ? AppStrings.restorationViewOriginal
                    : AppStrings.restorationViewResult),
          ),
        ),
        _saveButton(bytes, original: original),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
        future: widget.original,
        builder: (context, original) => FutureBuilder<Uint8List>(
          future: widget.result,
          builder: (context, result) {
            if (original.connectionState != ConnectionState.done ||
                result.connectionState != ConnectionState.done ||
                !original.hasData ||
                !result.hasData) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _preview(original, widget.onOriginalRetry, original: true),
                  _preview(result, widget.onResultRetry, original: false),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(AppStrings.restorationCompare,
                    style: Theme.of(context).textTheme.titleMedium),
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _photo(original.requireData,
                          AppStrings.restorationViewOriginal),
                      ClipRect(
                        clipper: _ComparisonClip(_position),
                        child: ColoredBox(
                          color: Theme.of(context).colorScheme.surface,
                          child: _photo(result.requireData,
                              AppStrings.restorationViewResult),
                        ),
                      ),
                      Align(
                        alignment: Alignment(_position * 2 - 1, 0),
                        child: VerticalDivider(
                          width: 2,
                          thickness: 2,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Slider(
                  value: _position,
                  onChanged: (position) => setState(() => _position = position),
                  semanticFormatterCallback: (value) =>
                      AppStrings.restorationComparisonPosition(
                          (value * 100).round()),
                ),
                _saveButton(original.requireData, original: true),
                _saveButton(result.requireData, original: false),
              ],
            );
          },
        ),
      );
}

class _ComparisonClip extends CustomClipper<Rect> {
  const _ComparisonClip(this.position);
  final double position;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * position, size.height);

  @override
  bool shouldReclip(_ComparisonClip oldClipper) =>
      position != oldClipper.position;
}

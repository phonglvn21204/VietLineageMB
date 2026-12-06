import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

import '../../../application/member_tools/member_tools_controller.dart';
import '../../../domain/repositories/member_tools_repository.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class AddAlbumPhotoScreen extends StatefulWidget {
  const AddAlbumPhotoScreen(
      {super.key, required this.tools, required this.albumId});

  final MemberToolsController tools;
  final int albumId;

  @override
  State<AddAlbumPhotoScreen> createState() => _AddAlbumPhotoScreenState();
}

class _AddAlbumPhotoScreenState extends State<AddAlbumPhotoScreen> {
  final _caption = TextEditingController();
  Uint8List? _bytes;
  String? _filename;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: AppSizes.uploadPhotoMaxDimension,
        maxHeight: AppSizes.uploadPhotoMaxDimension,
        imageQuality: AppSizes.uploadPhotoQuality,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      setState(() {
        _bytes = null;
        _filename = null;
      });
      if (await file.length() > albumPhotoMaxBytes) {
        if (mounted) setState(() => _error = AppStrings.mediaInvalidPhoto);
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > albumPhotoMaxBytes || albumPhotoMime(bytes) == null) {
        if (mounted) setState(() => _error = AppStrings.mediaInvalidPhoto);
        return;
      }
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        descriptor.dispose();
      } finally {
        buffer.dispose();
      }
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _filename = file.name;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _error = switch (error.code) {
            'photo_access_denied' ||
            'photo_access_restricted' =>
              AppStrings.photoLibraryPermission,
            _ => AppStrings.photoPickerUnavailable,
          });
    } catch (_) {
      if (mounted) setState(() => _error = AppStrings.mediaInvalidPhoto);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final bytes = _bytes;
    if (bytes == null || _busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.tools.uploadPhoto(
        widget.albumId,
        (bytes: bytes, caption: _caption.text),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = displayError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: Scaffold(
          appBar: AppBar(title: const Text(AppStrings.mediaAddPhoto)),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppSizes.page),
              children: [
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pick,
                  icon: const Icon(AppAssets.photoIcon),
                  label: const Text(AppStrings.mediaChoosePhoto),
                ),
                if (_bytes case final Uint8List bytes)
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: LayoutBuilder(
                      builder: (context, constraints) => Image.memory(
                        bytes,
                        fit: BoxFit.contain,
                        cacheWidth: (constraints.maxWidth *
                                MediaQuery.devicePixelRatioOf(context))
                            .round(),
                        semanticLabel: _filename,
                        errorBuilder: (_, __, ___) => const Center(
                            child: Text(AppStrings.mediaInvalidPhoto)),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSizes.gap),
                TextField(
                  controller: _caption,
                  enabled: !_busy,
                  maxLength: albumCaptionMaxLength,
                  decoration:
                      const InputDecoration(labelText: AppStrings.mediaCaption),
                ),
                if (_error case final String error)
                  Text(error,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                FilledButton(
                  onPressed: _busy || _bytes == null ? null : _save,
                  child: const Text(AppStrings.mediaAddPhoto),
                ),
                if (_busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      );
}

import 'package:flutter/material.dart';

import '../../../application/member_tools/member_tools_controller.dart';
import '../../../domain/repositories/member_tools_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class CreateAlbumScreen extends StatefulWidget {
  const CreateAlbumScreen({super.key, required this.tools});

  final MemberToolsController tools;

  @override
  State<CreateAlbumScreen> createState() => _CreateAlbumScreenState();
}

class _CreateAlbumScreenState extends State<CreateAlbumScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final album = await widget.tools.createAlbum((
        name: _name.text,
        description: _description.text,
      ));
      if (mounted) Navigator.of(context).pop(album);
    } catch (error) {
      if (mounted) setState(() => _error = displayError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_saving,
        child: Scaffold(
          appBar: AppBar(title: const Text(AppStrings.albumCreate)),
          body: SafeArea(
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(AppSizes.page),
                children: [
                  TextFormField(
                    controller: _name,
                    enabled: !_saving,
                    maxLength: albumNameMaxLength,
                    textInputAction: TextInputAction.next,
                    decoration:
                        const InputDecoration(labelText: AppStrings.albumName),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? AppStrings.albumNameRequired
                        : null,
                  ),
                  const SizedBox(height: AppSizes.gap),
                  TextFormField(
                    controller: _description,
                    enabled: !_saving,
                    maxLength: albumDescriptionMaxLength,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                        labelText: AppStrings.albumDescription),
                  ),
                  if (_error case final String error)
                    Text(error,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  const SizedBox(height: AppSizes.gap),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: const Text(AppStrings.albumCreate),
                  ),
                  if (_saving) const LinearProgressIndicator(),
                ],
              ),
            ),
          ),
        ),
      );
}

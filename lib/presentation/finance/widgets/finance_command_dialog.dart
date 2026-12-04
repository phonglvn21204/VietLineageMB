import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../application/events/event_calendar.dart';
import '../../../domain/models/private_photo.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_sizes.dart';

class FinanceField {
  const FinanceField(this.key, this.label,
      {this.value = '',
      this.number = false,
      this.max = 255,
      this.options = const {}});
  final String key, label, value;
  final bool number;
  final int max;
  final Map<String, String> options;
}

class FinanceCommandDialog extends StatefulWidget {
  const FinanceCommandDialog(
      {super.key, required this.title, required this.fields, this.upload});
  final String title;
  final List<FinanceField> fields;
  final Future<int> Function(PrivatePhoto)? upload;
  @override
  State<FinanceCommandDialog> createState() => _FinanceCommandDialogState();
}

class _FinanceCommandDialogState extends State<FinanceCommandDialog> {
  final _form = GlobalKey<FormState>();
  late final _controllers = {
    for (final f in widget.fields) f.key: TextEditingController(text: f.value)
  };
  bool _busy = false, _uploadAttempted = false;
  int? _proof;
  String? _error;
  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    if (_busy || _uploadAttempted) return;
    setState(() => _busy = true);
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (!mounted || picked == null) return;
      if (await picked.length() > 5242880) {
        if (!mounted) return;
        setState(() => _error = AppStrings.proofInvalidImage);
        return;
      }
      final photo =
          PrivatePhoto.parse(await picked.readAsBytes(), maxBytes: 5242880);
      if (!mounted) return;
      if (photo == null) {
        setState(() => _error = AppStrings.proofInvalidImage);
        return;
      }
      _uploadAttempted = true;
      final id = await widget.upload!(photo);
      if (mounted) {
        setState(() {
          _proof = id;
          _error = null;
        });
      }
    } catch (cause) {
      if (mounted) setState(() => _error = displayError(cause));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submit() {
    if (_busy ||
        !_form.currentState!.validate() ||
        (widget.upload != null && _proof == null)) {
      return;
    }
    final values = <String, dynamic>{};
    for (final f in widget.fields) {
      final value = _controllers[f.key]!.text.trim();
      values[f.key] = f.number ? int.parse(value) : value;
    }
    if (_proof != null) values['proofId'] = _proof;
    Navigator.pop(context, values);
  }

  String? _validate(FinanceField field, String? input) {
    final value = input?.trim() ?? '';
    if (value.isEmpty || value.length > field.max) {
      return AppStrings.financeInvalid;
    }
    if (field.number) {
      final n = int.tryParse(value);
      if (n == null || n < 1 || n > 999999999999) {
        return AppStrings.financeInvalid;
      }
    }
    if (field.options.isNotEmpty && !field.options.containsKey(value)) {
      return AppStrings.financeInvalid;
    }
    if (field.key == 'receivedAt' || field.key == 'occurredAt') {
      final date = EventCalendar.parse(value);
      if (date == null || EventCalendar.wire(date) != value) {
        return AppStrings.financeInvalid;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_busy,
      child: AlertDialog(
          title: Text(widget.title),
          content: SizedBox(
              width: 440,
              child: Form(
                  key: _form,
                  child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text(AppStrings.financeRecordedOnly),
                    for (final f in widget.fields)
                      Padding(
                          padding: const EdgeInsets.only(top: AppSizes.small),
                          child: f.options.isEmpty
                              ? TextFormField(
                                  controller: _controllers[f.key],
                                  enabled: !_busy,
                                  maxLength: f.max,
                                  keyboardType: f.number
                                      ? TextInputType.number
                                      : TextInputType.text,
                                  decoration:
                                      InputDecoration(labelText: f.label),
                                  validator: (v) => _validate(f, v))
                              : DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  value: f.options.containsKey(
                                          _controllers[f.key]!.text)
                                      ? _controllers[f.key]!.text
                                      : null,
                                  decoration:
                                      InputDecoration(labelText: f.label),
                                  items: [
                                    for (final e in f.options.entries)
                                      DropdownMenuItem(
                                          value: e.key, child: Text(e.value))
                                  ],
                                  onChanged: _busy
                                      ? null
                                      : (v) =>
                                          _controllers[f.key]!.text = v ?? '',
                                  validator: (v) => _validate(f, v))),
                    if (widget.upload != null)
                      OutlinedButton.icon(
                          onPressed: _busy || _uploadAttempted ? null : _pick,
                          icon: const Icon(Icons.attach_file),
                          label: Text(_proof == null
                              ? AppStrings.proofUpload
                              : AppStrings.proofVerified(_proof!))),
                    if (_busy) const CircularProgressIndicator(),
                    if (_error != null) Text(_error!),
                  ])))),
          actions: [
            TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                child: const Text(AppStrings.cancel)),
            FilledButton(
                onPressed: _busy || (widget.upload != null && _proof == null)
                    ? null
                    : _submit,
                child: const Text(AppStrings.financeConfirm))
          ]));
}

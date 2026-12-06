import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../application/account/profile_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/validation_utils.dart';
import '../../../shared_ui/widgets/app_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _fullName;
  String? _avatarUrl;
  bool _avatarTouched = false;
  bool _pickingAvatar = false;
  String? _pickError;

  @override
  void initState() {
    super.initState();
    final account = context.read<ProfileController>().account;
    _fullName = TextEditingController(text: account?.fullName ?? '');
    _avatarUrl = account?.avatarUrl;
  }

  @override
  void dispose() {
    _fullName.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    if (_pickingAvatar) return;
    setState(() {
      _pickingAvatar = true;
      _pickError = null;
    });
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: AppSizes.uploadImageMaxSide,
        maxHeight: AppSizes.uploadImageMaxSide,
        imageQuality: AppSizes.uploadImageQuality,
      );
      if (picked == null || !mounted) return;
      if (await picked.length() > 5 * 1024 * 1024) {
        if (mounted) setState(() => _pickError = AppStrings.avatarInvalidPhoto);
        return;
      }
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final url = await context.read<ProfileController>().uploadAvatar(bytes);
      if (!mounted || url == null) return;
      setState(() {
        _avatarUrl = url;
        _avatarTouched = true;
      });
    } catch (_) {
      if (mounted) setState(() => _pickError = AppStrings.avatarPickFailed);
    } finally {
      if (mounted) setState(() => _pickingAvatar = false);
    }
  }

  Future<void> _submit() async {
    if (_pickingAvatar ||
        context.read<ProfileController>().uploadingAvatar ||
        _form.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await context.read<ProfileController>().saveProfile(
          fullName: _fullName.text,
          updateAvatar: _avatarTouched,
          avatarUrl: _avatarUrl,
        );
    if (!mounted || !ok) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.profileUpdated)),
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProfileController>();
    final busy =
        controller.busy || controller.uploadingAvatar || _pickingAvatar;
    final hasAvatar = _avatarUrl != null && _avatarUrl!.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.editProfile)),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSizes.page),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: AppSizes.formMaxWidth),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: CircleAvatar(
                              radius: AppSizes.avatarRadius,
                              backgroundColor: AppColors.greenSoft,
                              foregroundColor: AppColors.green,
                              foregroundImage:
                                  hasAvatar ? NetworkImage(_avatarUrl!) : null,
                              onForegroundImageError:
                                  hasAvatar ? (_, __) {} : null,
                              child: const Icon(
                                AppAssets.profileIcon,
                                size: AppSizes.avatarRadius,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSizes.small),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: AppSizes.small,
                            children: [
                              OutlinedButton.icon(
                                onPressed: busy ? null : _pickAvatar,
                                icon: const Icon(AppAssets.cameraIcon),
                                label: Text(controller.uploadingAvatar
                                    ? AppStrings.loading
                                    : AppStrings.changeAvatar),
                              ),
                              if (hasAvatar)
                                TextButton(
                                  onPressed: busy
                                      ? null
                                      : () => setState(() {
                                            _avatarUrl = null;
                                            _avatarTouched = true;
                                          }),
                                  child: const Text(AppStrings.removeAvatar),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.medium),
                          TextFormField(
                            controller: _fullName,
                            enabled: !busy,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: const InputDecoration(
                              labelText: AppStrings.fullName,
                              prefixIcon: Icon(AppAssets.profileIcon),
                            ),
                            validator: ValidationUtils.fullName,
                          ),
                          if (_pickError != null || controller.error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSizes.gap),
                              child: Text(
                                _pickError ?? controller.error!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: AppSizes.page),
                          AppButton(
                            label: AppStrings.saveProfile,
                            busy: busy,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

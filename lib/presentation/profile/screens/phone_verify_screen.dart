import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../application/account/profile_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/validation_utils.dart';
import '../../../shared_ui/widgets/app_button.dart';

class PhoneVerifyScreen extends StatefulWidget {
  const PhoneVerifyScreen({super.key});

  @override
  State<PhoneVerifyScreen> createState() => _PhoneVerifyScreenState();
}

class _PhoneVerifyScreenState extends State<PhoneVerifyScreen> {
  final _phoneForm = GlobalKey<FormState>();
  final _otpForm = GlobalKey<FormState>();
  late final TextEditingController _phone;
  final _otp = TextEditingController();

  @override
  void initState() {
    super.initState();
    _phone = TextEditingController(
      text: context.read<ProfileController>().account?.phone ?? '',
    );
  }

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (_phoneForm.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    await context.read<ProfileController>().sendPhoneOtp(_phone.text);
  }

  Future<void> _verify() async {
    if (_otpForm.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    final ok =
        await context.read<ProfileController>().verifyPhoneOtp(_otp.text);
    if (!mounted || !ok) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.phoneVerifiedSuccess)),
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProfileController>();
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.verifyPhoneTitle)),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.page),
            child: Center(
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: AppSizes.formMaxWidth),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(AppStrings.verifyPhoneHint),
                        const SizedBox(height: AppSizes.medium),
                        Form(
                          key: _phoneForm,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _phone,
                                enabled: !controller.busy,
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _sendOtp(),
                                decoration: const InputDecoration(
                                  labelText: AppStrings.phoneLabel,
                                  prefixIcon: Icon(AppAssets.phoneIcon),
                                ),
                                validator: ValidationUtils.requiredPhone,
                              ),
                              const SizedBox(height: AppSizes.gap),
                              OutlinedButton(
                                onPressed: controller.busy ? null : _sendOtp,
                                child: const Text(AppStrings.sendPhoneOtp),
                              ),
                            ],
                          ),
                        ),
                        if (controller.phoneOtpSent) ...[
                          const SizedBox(height: AppSizes.medium),
                          Form(
                            key: _otpForm,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  controller: _otp,
                                  enabled: !controller.busy,
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.done,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  onFieldSubmitted: (_) => _verify(),
                                  maxLength: 6,
                                  decoration: const InputDecoration(
                                    labelText: AppStrings.otpCodeLabel,
                                    prefixIcon: Icon(AppAssets.keyIcon),
                                    counterText: '',
                                  ),
                                  validator: ValidationUtils.otp6,
                                ),
                                const SizedBox(height: AppSizes.gap),
                                AppButton(
                                  label: AppStrings.confirmPhoneOtp,
                                  busy: controller.busy,
                                  onPressed: _verify,
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (controller.message != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSizes.gap),
                            child: Text(
                              controller.message!,
                              style: const TextStyle(color: AppColors.green),
                            ),
                          ),
                        if (controller.error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSizes.gap),
                            child: Text(
                              controller.error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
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
    );
  }
}

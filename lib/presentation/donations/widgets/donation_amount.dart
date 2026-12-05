import 'package:flutter/material.dart';
import '../../../domain/models/donation.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_colors.dart';

String donationMoney(int? value) {
  if (value == null) return AppStrings.donationUnknown;
  final digits = value.abs().toString();
  final result = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) result.write('.');
    result.write(digits[i]);
  }
  return AppStrings.vndAmount(result.toString());
}

String donationStatus(Donation value) {
  if (value.origin == 'LEGACY_UNRECONCILED') return AppStrings.donationLegacy;
  if (value.refundState == 'FULL') return AppStrings.donationRefunded;
  if (value.refundState == 'PARTIAL') return AppStrings.donationPartial;
  return switch (value.status) {
    'PENDING' => AppStrings.donationPending,
    'SUCCESS' => AppStrings.donationConfirmed,
    'FAILED' => AppStrings.donationFailed,
    'REFUNDED' => AppStrings.donationRefunded,
    _ => AppStrings.donationUnknown,
  };
}

class DonationAmount extends StatelessWidget {
  const DonationAmount({
    super.key,
    required this.label,
    required this.amount,
    this.prominent = false,
    this.dark = false,
  });
  final String label;
  final int? amount;
  final bool prominent;
  final bool dark;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSizes.small),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: prominent && !dark ? AppColors.goldSoft : null,
            gradient: dark
                ? const LinearGradient(
                    colors: [AppColors.greenHighlight, AppColors.green],
                  )
                : null,
            borderRadius: BorderRadius.circular(AppSizes.controlRadius),
          ),
          child: Padding(
            padding: prominent || dark
                ? const EdgeInsets.all(AppSizes.medium)
                : EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: dark ? AppColors.goldSoft : null,
                      ),
                ),
                Text(
                  donationMoney(amount),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: dark
                            ? AppColors.goldLight
                            : prominent
                                ? AppColors.green
                                : AppColors.ink,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
}

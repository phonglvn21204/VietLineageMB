import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../domain/models/donation.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/app_section.dart';
import 'donation_amount.dart';

class PaymentInstructions extends StatelessWidget {
  const PaymentInstructions(
      {super.key, required this.value, required this.expired});
  final DonationInstructions value;
  final bool expired;

  Future<void> _copy(BuildContext context, String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(AppStrings.donationCopied)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(AppStrings.donationCopyFailed)));
      }
    }
  }

  Widget _field(BuildContext context, String label, String text) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          SelectableText(text),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _copy(context, text),
              icon: const Icon(Icons.copy_outlined),
              label: Text(AppStrings.donationCopy(label)),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final local = value.expiresAt.toUtc().add(const Duration(hours: 7));
    final date =
        local.toIso8601String().split('.').first.replaceFirst('T', ' ');
    return AppSection(title: AppStrings.donationTransfer, children: [
      Text(AppStrings.donationDeadline(date)),
      if (expired)
        const Text(AppStrings.donationExpired)
      else ...[
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: AspectRatio(
              aspectRatio: 1,
              child: Image.network(
                value.qrUri.toString(),
                fit: BoxFit.contain,
                semanticLabel: AppStrings.donationQr,
                errorBuilder: (_, __, ___) =>
                    const Center(child: Text(AppStrings.donationQrUnavailable)),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.small),
        _field(context, AppStrings.donationBank, value.bankSource),
        _field(context, AppStrings.donationHolder, value.holderName),
        _field(context, AppStrings.donationAccount, value.accountNumber),
        DonationAmount(
            label: AppStrings.donationAmountVnd, amount: value.amount),
        TextButton(
            onPressed: () => _copy(context, value.amount.toString()),
            child: Text(AppStrings.donationCopy(AppStrings.donationAmountVnd))),
        _field(context, AppStrings.donationContent, value.transferContent),
        _field(context, AppStrings.donationCode, value.paymentCode),
        const Text(AppStrings.donationPendingNotice),
      ],
    ]);
  }
}

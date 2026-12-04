import 'package:flutter/material.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class ClanHeader extends StatelessWidget {
  const ClanHeader({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSizes.medium),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(AppStrings.greeting(name), style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: AppSizes.small),
      const Text(AppStrings.chooseClanHint),
    ]),
  );
}

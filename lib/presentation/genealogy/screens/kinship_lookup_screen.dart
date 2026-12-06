import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/genealogy/kinship_controller.dart';
import '../../../domain/models/family_graph.dart';
import '../../../domain/models/family_member_detail.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/member_picker_sheet.dart';

class KinshipLookupScreen extends StatelessWidget {
  const KinshipLookupScreen({super.key});

  Future<void> _pickMember(
    BuildContext context,
    KinshipController controller,
    bool isPersonA,
  ) async {
    final chosen = await showModalBottomSheet<FamilyGraphNode>(
      context: context,
      isScrollControlled: true,
      builder: (_) => MemberPickerSheet(
        title:
            isPersonA ? AppStrings.kinshipPersonA : AppStrings.kinshipPersonB,
        members: controller.members,
        excludedMemberId:
            isPersonA ? controller.personB?.id : controller.personA?.id,
      ),
    );
    if (chosen == null) {
      return;
    }
    if (isPersonA) {
      controller.selectPersonA(chosen);
    } else {
      controller.selectPersonB(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<KinshipController>();
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.kinshipTitle)),
      body: SafeArea(
        child: controller.loadingMembers && controller.members.isEmpty
            ? const Center(child: LoadingView())
            : controller.error != null && controller.members.isEmpty
                ? Center(
                    child: ErrorRetryView(
                      message: controller.error!,
                      onRetry: controller.open,
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    children: [
                      Text(
                        AppStrings.kinshipSubtitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.secondaryText,
                            ),
                      ),
                      const SizedBox(height: AppSizes.medium),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSizes.medium),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _PersonSelectorCard(
                                label: AppStrings.kinshipPersonA,
                                member: controller.personA,
                                onTap: () =>
                                    _pickMember(context, controller, true),
                              ),
                              const SizedBox(height: AppSizes.small),
                              Center(
                                child: TextButton.icon(
                                  onPressed: controller.swap,
                                  icon: const Icon(AppAssets.swapIcon),
                                  label: const Text(AppStrings.kinshipSwap),
                                ),
                              ),
                              const SizedBox(height: AppSizes.small),
                              _PersonSelectorCard(
                                label: AppStrings.kinshipPersonB,
                                member: controller.personB,
                                onTap: () =>
                                    _pickMember(context, controller, false),
                              ),
                              const SizedBox(height: AppSizes.medium),
                              Text(
                                AppStrings.kinshipVocabularyLabel,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: AppSizes.small),
                              Wrap(
                                spacing: AppSizes.small,
                                runSpacing: AppSizes.small,
                                children: [
                                  ChoiceChip(
                                    label: const Text(AppStrings.kinshipNorth),
                                    selected:
                                        controller.vocabulary == 'NORTHERN',
                                    onSelected: (_) =>
                                        controller.setVocabulary('NORTHERN'),
                                  ),
                                  ChoiceChip(
                                    label:
                                        const Text(AppStrings.kinshipCentral),
                                    selected:
                                        controller.vocabulary == 'CENTRAL',
                                    onSelected: (_) =>
                                        controller.setVocabulary('CENTRAL'),
                                  ),
                                  ChoiceChip(
                                    label: const Text(AppStrings.kinshipSouth),
                                    selected:
                                        controller.vocabulary == 'SOUTHERN',
                                    onSelected: (_) =>
                                        controller.setVocabulary('SOUTHERN'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSizes.gap),
                              Text(
                                AppStrings.kinshipJuniorLabel,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: AppSizes.small),
                              Wrap(
                                spacing: AppSizes.small,
                                runSpacing: AppSizes.small,
                                children: [
                                  ChoiceChip(
                                    label: const Text(AppStrings.kinshipChau),
                                    selected:
                                        controller.juniorAddress == 'CHAU',
                                    onSelected: (_) =>
                                        controller.setJuniorAddress('CHAU'),
                                  ),
                                  ChoiceChip(
                                    label: const Text(AppStrings.kinshipCon),
                                    selected: controller.juniorAddress == 'CON',
                                    onSelected: (_) =>
                                        controller.setJuniorAddress('CON'),
                                  ),
                                ],
                              ),
                              if (controller.error != null) ...[
                                const SizedBox(height: AppSizes.gap),
                                Text(
                                  controller.error!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSizes.medium),
                              FilledButton.icon(
                                onPressed: controller.loadingKinship
                                    ? null
                                    : controller.lookup,
                                icon: const Icon(AppAssets.kinshipIcon),
                                label: controller.loadingKinship
                                    ? const SizedBox(
                                        height: AppSizes.progressSize,
                                        width: AppSizes.progressSize,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text(
                                        AppStrings.kinshipLookupAction),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (controller.result != null) ...[
                        const SizedBox(height: AppSizes.medium),
                        _KinshipResultView(
                          result: controller.result!,
                          nameA: controller.personA?.fullName ?? '',
                          nameB: controller.personB?.fullName ?? '',
                        ),
                      ],
                    ],
                  ),
      ),
    );
  }
}

class _PersonSelectorCard extends StatelessWidget {
  const _PersonSelectorCard({
    required this.label,
    required this.member,
    required this.onTap,
  });

  final String label;
  final FamilyGraphNode? member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radius),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(AppAssets.nextIcon),
        ),
        child: Text(
          member?.fullName ?? AppStrings.selectMemberPrompt,
          style: TextStyle(
            color: member == null ? AppColors.secondaryText : AppColors.ink,
            fontWeight: member == null ? FontWeight.normal : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _KinshipResultView extends StatelessWidget {
  const _KinshipResultView({
    required this.result,
    required this.nameA,
    required this.nameB,
  });

  final KinshipResult result;
  final String nameA;
  final String nameB;

  @override
  Widget build(BuildContext context) {
    if (result.relations.isEmpty) {
      return Card(
        color: AppColors.goldSoft,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.medium),
          child: Text(
            result.message != null && result.message!.trim().isNotEmpty
                ? result.message!.trim()
                : AppStrings.kinshipNoRelation,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.goldText,
                ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final relation in result.relations)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.gap),
            child: Card(
              color: AppColors.greenSoft,
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.medium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (relation.fromCallsTo != null &&
                        relation.fromCallsTo!.trim().isNotEmpty) ...[
                      Text(
                        AppStrings.kinshipCallsLine(nameA, nameB),
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: AppColors.secondaryText,
                                ),
                      ),
                      Text(
                        relation.fromCallsTo!.trim(),
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: AppColors.green,
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                      if (_extraDescription(
                        relation.fromCallsTo!,
                        relation.fromToDescription,
                      )
                          case final description?)
                        Text(description),
                      const SizedBox(height: AppSizes.gap),
                    ],
                    if (relation.toCallsFrom != null &&
                        relation.toCallsFrom!.trim().isNotEmpty) ...[
                      Text(
                        AppStrings.kinshipCallsLine(nameB, nameA),
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: AppColors.secondaryText,
                                ),
                      ),
                      Text(
                        relation.toCallsFrom!.trim(),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppColors.heritageRed,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (_extraDescription(
                        relation.toCallsFrom!,
                        relation.toFromDescription,
                      )
                          case final description?)
                        Text(description),
                    ],
                    if (relation.paths.isNotEmpty) ...[
                      const Divider(
                          height: AppSizes.large, color: AppColors.border),
                      Text(
                        AppStrings.kinshipPathTitle,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: AppSizes.small),
                      _PathChain(
                        path: relation.paths.first,
                        result: result,
                      ),
                    ],
                    if (relation.missingFacts.isNotEmpty) ...[
                      const SizedBox(height: AppSizes.gap),
                      Text(
                        AppStrings.kinshipMissingFacts,
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: AppColors.goldText,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      const SizedBox(height: AppSizes.tiny),
                      for (final fact in relation.missingFacts)
                        Text(AppStrings.kinshipMissingFact(fact)),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PathChain extends StatelessWidget {
  const _PathChain({required this.path, required this.result});
  final KinshipPath path;
  final KinshipResult result;

  @override
  Widget build(BuildContext context) {
    final ids = <int>[...path.fromMembers];
    for (final id in path.toMembers.reversed) {
      if (ids.isEmpty || ids.last != id) {
        ids.add(id);
      }
    }
    if (ids.isEmpty) {
      return const SizedBox.shrink();
    }
    return Wrap(
      spacing: AppSizes.tiny,
      runSpacing: AppSizes.tiny,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < ids.length; i++) ...[
          Chip(
            label: Text(
              result.nodeById(ids[i])?.fullName ?? AppStrings.optionId(ids[i]),
            ),
          ),
          if (i < ids.length - 1) const Icon(AppAssets.nextIcon, size: 16),
        ],
      ],
    );
  }
}

/// The backend sometimes repeats the title as its description ("cha" and
/// "cha"); show the description only when it adds something.
String? _extraDescription(String title, String? description) {
  final text = description?.trim();
  if (text == null || text.isEmpty) {
    return null;
  }
  return text.toLowerCase() == title.trim().toLowerCase() ? null : text;
}

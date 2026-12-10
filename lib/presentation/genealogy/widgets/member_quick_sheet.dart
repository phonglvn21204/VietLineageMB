import 'package:flutter/material.dart';

import '../../../domain/models/family_graph.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class MemberQuickSheet extends StatelessWidget {
  const MemberQuickSheet({
    super.key,
    required this.node,
    required this.graph,
    required this.onViewDetail,
    required this.onFocus,
    required this.onKinship,
    required this.onJumpToRelative,
    this.onReport,
    this.onProposal,
    this.onReportRelationship,
    this.onLoadChildren,
    this.onLoadPartners,
  });

  final FamilyGraphNode node;
  final FamilyGraph graph;
  final VoidCallback onViewDetail;
  final VoidCallback onFocus;
  final VoidCallback onKinship;
  final ValueChanged<FamilyGraphNode> onJumpToRelative;
  final VoidCallback? onReport, onProposal, onReportRelationship;
  final VoidCallback? onLoadChildren, onLoadPartners;

  @override
  Widget build(BuildContext context) {
    final parents = graph.parentsOf(node.id);
    final partners = graph.partnersOf(node.id);
    final children = graph.childrenOf(node.id);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.large),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: node.gender == 'FEMALE'
                      ? AppColors.dangerSoft
                      : AppColors.greenSoft,
                  foregroundColor: node.gender == 'FEMALE'
                      ? AppColors.heritageRed
                      : AppColors.green,
                  child: const Icon(AppAssets.profileIcon),
                ),
                const SizedBox(width: AppSizes.gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        node.fullName,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                      Text(
                        [
                          AppStrings.genderDisplay(node.gender),
                          AppStrings.lifeStatusDisplay(node.lifeStatus),
                          if (node.lifespanLabel.isNotEmpty) node.lifespanLabel,
                        ].join(' · '),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.secondaryText,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (parents.isNotEmpty ||
                partners.isNotEmpty ||
                children.isNotEmpty) ...[
              const SizedBox(height: AppSizes.medium),
              if (parents.isNotEmpty)
                _RelativeChips(
                  label: AppStrings.memberParents,
                  members: parents,
                  onTap: onJumpToRelative,
                ),
              if (partners.isNotEmpty)
                _RelativeChips(
                  label: AppStrings.memberPartners,
                  members: partners,
                  onTap: onJumpToRelative,
                ),
              if (children.isNotEmpty)
                _RelativeChips(
                  label: AppStrings.memberChildren,
                  members: children,
                  onTap: onJumpToRelative,
                ),
            ],
            if (onLoadChildren != null || onLoadPartners != null)
              Wrap(
                spacing: AppSizes.small,
                children: [
                  if (onLoadChildren != null)
                    ActionChip(
                      label: const Text(AppStrings.graphMoreChildren),
                      onPressed: onLoadChildren,
                    ),
                  if (onLoadPartners != null)
                    ActionChip(
                      label: const Text(AppStrings.graphMorePartners),
                      onPressed: onLoadPartners,
                    ),
                ],
              ),
            const SizedBox(height: AppSizes.medium),
            FilledButton.icon(
              onPressed: onViewDetail,
              icon: const Icon(AppAssets.profileIcon),
              label: const Text(AppStrings.viewMemberDetail),
            ),
            const SizedBox(height: AppSizes.small),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: onFocus,
                  icon: const Icon(AppAssets.fitScreenIcon),
                  label: const Text(AppStrings.focusOnMember),
                ),
                const SizedBox(height: AppSizes.tiny),
                OutlinedButton.icon(
                  onPressed: onKinship,
                  icon: const Icon(AppAssets.kinshipIcon),
                  label: const Text(AppStrings.kinshipTitle),
                ),
                if (onReport != null)
                  TextButton.icon(
                      onPressed: onReport,
                      icon: const Icon(Icons.flag_outlined),
                      label: const Text(AppStrings.feedbackMemberReport)),
                if (onProposal != null && !node.archived)
                  TextButton.icon(
                      onPressed: onProposal,
                      icon: const Icon(Icons.edit_note),
                      label: const Text(AppStrings.feedbackProposals)),
                if (onReportRelationship != null &&
                    graph.edges.any((edge) =>
                        edge.fromMemberId == node.id ||
                        edge.toMemberId == node.id))
                  TextButton.icon(
                      onPressed: onReportRelationship,
                      icon: const Icon(Icons.flag_outlined),
                      label: const Text(AppStrings.feedbackRelationshipReport)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RelativeChips extends StatelessWidget {
  const _RelativeChips({
    required this.label,
    required this.members,
    required this.onTap,
  });

  final String label;
  final List<FamilyGraphNode> members;
  final ValueChanged<FamilyGraphNode> onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.small),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.secondaryText,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: AppSizes.tiny),
          Wrap(
            spacing: AppSizes.small,
            runSpacing: AppSizes.tiny,
            children: [
              for (final member in members)
                ActionChip(
                  label: Text(member.fullName),
                  onPressed: () => onTap(member),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

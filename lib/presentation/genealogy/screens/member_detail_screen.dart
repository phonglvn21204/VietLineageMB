import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../application/genealogy/member_detail_controller.dart';
import '../../../domain/models/family_graph.dart';
import '../../../domain/models/family_member_detail.dart';
import '../../../domain/models/request_center.dart';
import '../../../domain/repositories/request_center_repository.dart';
import '../../feedback/screens/feedback_action_screen.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/member_evidence_tab.dart';

/// Profile is read-only; a submitted suggestion is not a direct edit.
class MemberDetailScreen extends StatelessWidget {
  const MemberDetailScreen({super.key, this.requests});
  final RequestCenterRepository? requests;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<MemberDetailController>();
    final member = controller.member;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            member?.fullName ?? AppStrings.memberDetailTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          bottom: member == null
              ? null
              : const TabBar(
                  // The app bar is dark green, so the default primary label
                  // colour would make the selected tab invisible.
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white70,
                  indicatorColor: AppColors.gold,
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(text: AppStrings.memberTabOverview),
                    Tab(text: AppStrings.memberTabEvidence),
                  ],
                ),
        ),
        body: SafeArea(
          child: _buildBody(context, controller, member),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    MemberDetailController controller,
    FamilyMemberDetail? member,
  ) {
    if (controller.loading && member == null) {
      return const Center(child: LoadingView());
    }
    if (controller.error != null && member == null) {
      return Center(
        child: SingleChildScrollView(
          child: ErrorRetryView(
            message: controller.error!,
            onRetry: controller.open,
          ),
        ),
      );
    }
    if (member == null) {
      return const Center(child: EmptyState(message: AppStrings.unknownError));
    }

    return TabBarView(
      children: [
        _OverviewTab(
            member: member, controller: controller, requests: requests),
        MemberEvidenceTab(
          items: controller.evidence,
          hasMore: controller.hasMoreEvidence,
          loadingMore: controller.loadingMoreEvidence,
          onLoadMore: controller.loadMoreEvidence,
          onFetchDownloadUrl: controller.fetchEvidenceDownloadUrl,
          onRefresh: controller.open,
        ),
      ],
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab(
      {required this.member, required this.controller, this.requests});

  final FamilyMemberDetail member;
  final MemberDetailController controller;
  final RequestCenterRepository? requests;

  @override
  Widget build(BuildContext context) {
    final hasAvatar =
        member.avatarUrl != null && member.avatarUrl!.trim().isNotEmpty;
    final hasLinks = controller.parents.isNotEmpty ||
        controller.partners.isNotEmpty ||
        controller.children.isNotEmpty;

    return RefreshIndicator(
      onRefresh: controller.open,
      child: ListView(
        padding: const EdgeInsets.all(AppSizes.medium),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.medium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: AppSizes.avatarRadius,
                        backgroundColor: member.gender == 'FEMALE'
                            ? AppColors.dangerSoft
                            : AppColors.greenSoft,
                        foregroundColor: member.gender == 'FEMALE'
                            ? AppColors.heritageRed
                            : AppColors.green,
                        // The icon stays underneath the photo, so a broken
                        // link still shows a person instead of a blank disc.
                        foregroundImage: hasAvatar
                            ? NetworkImage(member.avatarUrl!.trim())
                            : null,
                        onForegroundImageError: hasAvatar ? (_, __) {} : null,
                        child: const Icon(AppAssets.profileIcon,
                            size: AppSizes.avatarRadius),
                      ),
                      const SizedBox(width: AppSizes.medium),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              member.fullName,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: AppSizes.tiny),
                            Wrap(
                              spacing: AppSizes.small,
                              runSpacing: AppSizes.tiny,
                              children: [
                                Chip(
                                  label: Text(
                                    AppStrings.genderDisplay(member.gender),
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    AppStrings.lifeStatusDisplay(
                                      member.lifeStatus,
                                    ),
                                  ),
                                ),
                                if (member.generationLevel != null)
                                  Chip(
                                    label: Text(
                                      AppStrings.generationTitle(
                                        member.generationLevel!,
                                      ),
                                    ),
                                  ),
                                if (member.archived)
                                  const Chip(
                                    label: Text(AppStrings.memberArchivedBadge),
                                  ),
                                if (member.unknownName)
                                  const Chip(
                                    label: Text(
                                      AppStrings.memberUnknownNameBadge,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.medium),
                  Wrap(
                    spacing: AppSizes.small,
                    runSpacing: AppSizes.small,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => GoRouter.maybeOf(context)?.push(
                          AppRoutes.familyTree(
                            controller.clanId,
                            controller.treeId,
                            focusMemberId: member.id,
                          ),
                        ),
                        icon: const Icon(AppAssets.treeIcon),
                        label: const Text(AppStrings.graphModeDiagram),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => GoRouter.maybeOf(context)?.push(
                          AppRoutes.treeKinship(
                            controller.clanId,
                            controller.treeId,
                            fromMemberId: member.id,
                          ),
                        ),
                        icon: const Icon(AppAssets.kinshipIcon),
                        label: const Text(AppStrings.kinshipTitle),
                      ),
                      if (requests != null) ...[
                        OutlinedButton.icon(
                          onPressed: () => openTargetReport(
                              context,
                              requests!,
                              FeedbackTarget.member(controller.treeId,
                                  member.id, member.fullName)),
                          icon: const Icon(Icons.flag_outlined),
                          label: const Text(AppStrings.feedbackMemberReport),
                        ),
                        if (!member.archived && !member.erasurePending)
                          OutlinedButton.icon(
                            onPressed: () => openMemberSuggestion(context,
                                requests!, controller.treeId, member.id),
                            icon: const Icon(Icons.edit_note),
                            label: const Text(AppStrings.feedbackProposals),
                          ),
                        if (controller.neighborhood?.edges.any((edge) =>
                                edge.fromMemberId == member.id ||
                                edge.toMemberId == member.id) ==
                            true)
                          OutlinedButton.icon(
                            onPressed: () => openRelationshipReport(context,
                                requests!, controller.neighborhood!, member.id),
                            icon: const Icon(Icons.flag_outlined),
                            label: const Text(
                                AppStrings.feedbackRelationshipReport),
                          ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSizes.gap),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.medium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.memberPersonalInfo,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: AppSizes.small),
                  _InfoRow(
                    label: member.birthDateIsYearOnly
                        ? AppStrings.memberBirthYear
                        : AppStrings.memberBirthDate,
                    value: member.formattedBirthDate ?? AppStrings.notUpdated,
                  ),
                  if (member.formattedDeathDate != null ||
                      member.lifeStatus == 'DECEASED')
                    _InfoRow(
                      label: member.deathDateIsYearOnly
                          ? AppStrings.memberDeathYear
                          : AppStrings.memberDeathDate,
                      value: member.formattedDeathDate ?? AppStrings.notUpdated,
                    ),
                  if (member.formattedDeathAnniversary != null)
                    _InfoRow(
                      label: AppStrings.memberDeathAnniversary,
                      value: member.formattedDeathAnniversary!,
                    ),
                  _InfoRow(
                    label: AppStrings.memberHometown,
                    value: (member.hometown != null &&
                            member.hometown!.trim().isNotEmpty)
                        ? member.hometown!.trim()
                        : AppStrings.notUpdated,
                  ),
                  _InfoRow(
                    label: AppStrings.visibilityLabel,
                    value: AppStrings.visibilityDisplay(member.visibility),
                  ),
                  if (member.names.isNotEmpty)
                    _InfoRow(
                      label: AppStrings.memberOtherNames,
                      value: member.names.map((e) => e.value).join(', '),
                    ),
                  if (member.biography != null &&
                      member.biography!.trim().isNotEmpty) ...[
                    const Divider(
                        height: AppSizes.large, color: AppColors.border),
                    Text(
                      AppStrings.memberBiography,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.secondaryText,
                          ),
                    ),
                    const SizedBox(height: AppSizes.tiny),
                    Text(member.biography!.trim()),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSizes.gap),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.medium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.memberFamilyLinks,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: AppSizes.small),
                  if (!hasLinks)
                    Text(
                      AppStrings.memberNoLinks,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.secondaryText,
                          ),
                    )
                  else ...[
                    if (controller.parents.isNotEmpty)
                      _FamilyGroupSection(
                        title: AppStrings.memberParents,
                        members: controller.parents,
                        onOpen: (target) => GoRouter.maybeOf(context)?.push(
                          AppRoutes.memberDetail(
                            controller.clanId,
                            controller.treeId,
                            target.id,
                          ),
                        ),
                      ),
                    if (controller.partners.isNotEmpty)
                      _FamilyGroupSection(
                        title: AppStrings.memberPartners,
                        members: controller.partners,
                        onOpen: (target) => GoRouter.maybeOf(context)?.push(
                          AppRoutes.memberDetail(
                            controller.clanId,
                            controller.treeId,
                            target.id,
                          ),
                        ),
                      ),
                    if (controller.children.isNotEmpty)
                      _FamilyGroupSection(
                        title: AppStrings.memberChildren,
                        members: controller.children,
                        onOpen: (target) => GoRouter.maybeOf(context)?.push(
                          AppRoutes.memberDetail(
                            controller.clanId,
                            controller.treeId,
                            target.id,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final labelStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.secondaryText,
        );
    final valueStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
        );
    if (stacked) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSizes.tiny),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: labelStyle),
            Text(value, style: valueStyle),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.tiny),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: labelStyle)),
          const SizedBox(width: AppSizes.small),
          Expanded(
            flex: 3,
            child: Text(value, style: valueStyle, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

class _FamilyGroupSection extends StatelessWidget {
  const _FamilyGroupSection({
    required this.title,
    required this.members,
    required this.onOpen,
  });

  final String title;
  final List<FamilyGraphNode> members;
  final ValueChanged<FamilyGraphNode> onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.small),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.secondaryText,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: AppSizes.tiny),
          for (final item in members)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(AppAssets.profileIcon, size: 20),
              title: Text(item.fullName),
              subtitle: item.lifespanLabel.isNotEmpty
                  ? Text(item.lifespanLabel)
                  : null,
              trailing: const Icon(AppAssets.nextIcon),
              onTap: () => onOpen(item),
            ),
        ],
      ),
    );
  }
}

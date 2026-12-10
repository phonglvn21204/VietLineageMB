import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../application/genealogy/tree_graph_controller.dart';
import '../../../domain/genealogy/tree_layout_engine.dart';
import '../../../domain/models/branch_graph.dart';
import '../../../domain/models/family_graph.dart';
import '../../../domain/models/request_center.dart';
import '../../../domain/repositories/request_center_repository.dart';
import '../../feedback/screens/feedback_action_screen.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/branch_graph_controls.dart';
import '../widgets/family_graph_canvas.dart';
import '../widgets/generation_directory_view.dart';
import '../widgets/member_quick_sheet.dart';

class FamilyTreeGraphScreen extends StatelessWidget {
  const FamilyTreeGraphScreen({super.key, this.requests});
  final RequestCenterRepository? requests;

  Future<void> _openQuickSheet(
    BuildContext context,
    TreeGraphController controller,
    FamilyGraphNode node,
  ) async {
    final graph = controller.graph;
    if (graph == null) {
      return;
    }
    VoidCallback? expand(BuildContext sheetContext, BranchExpansionKind kind) {
      if (!controller.canExpandMember(node.id, kind)) return null;
      return () {
        Navigator.of(sheetContext).pop();
        controller.expandBranchMember(node.id, kind);
      };
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => MemberQuickSheet(
        node: node,
        graph: graph,
        onLoadChildren: expand(sheetContext, BranchExpansionKind.children),
        onLoadPartners: expand(sheetContext, BranchExpansionKind.partners),
        onReport: requests == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                openTargetReport(
                    context,
                    requests!,
                    FeedbackTarget.member(
                        controller.treeId, node.id, node.fullName));
              },
        onProposal: requests == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                openMemberSuggestion(
                    context, requests!, controller.treeId, node.id);
              },
        onReportRelationship: requests == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                openRelationshipReport(context, requests!, graph, node.id);
              },
        onViewDetail: () {
          Navigator.of(sheetContext).pop();
          GoRouter.maybeOf(context)?.push(
            AppRoutes.memberDetail(
              controller.clanId,
              controller.treeId,
              node.id,
            ),
          );
        },
        onFocus: () {
          Navigator.of(sheetContext).pop();
          controller.focusOn(node.id);
        },
        onKinship: () {
          Navigator.of(sheetContext).pop();
          GoRouter.maybeOf(context)?.push(
            AppRoutes.treeKinship(
              controller.clanId,
              controller.treeId,
              fromMemberId: node.id,
            ),
          );
        },
        onJumpToRelative: (relative) {
          Navigator.of(sheetContext).pop();
          _openQuickSheet(context, controller, relative);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TreeGraphController>();
    final graph = controller.graph;
    final layout = controller.layout;
    final focusNode = controller.focusMemberId == null || graph == null
        ? null
        : graph.nodeById(controller.focusMemberId!);

    return Scaffold(
      appBar: AppBar(
        // Tree names are long and often differ only at the end
        // ("…miền Nam/Trung/Bắc"), so allow two smaller lines.
        title: Text(
          controller.tree?.name ?? AppStrings.familyTrees,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: AppSizes.compactTitleSize),
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.searchMembersTitle,
            icon: const Icon(AppAssets.searchIcon),
            onPressed: () => GoRouter.maybeOf(context)?.push(
              AppRoutes.treeSearch(controller.clanId, controller.treeId),
            ),
          ),
          IconButton(
            tooltip: AppStrings.kinshipTitle,
            icon: const Icon(AppAssets.kinshipIcon),
            onPressed: () => GoRouter.maybeOf(context)?.push(
              AppRoutes.treeKinship(
                controller.clanId,
                controller.treeId,
                fromMemberId: controller.focusMemberId,
              ),
            ),
          ),
          IconButton(
            tooltip: AppStrings.refresh,
            icon: const Icon(AppAssets.refreshIcon),
            onPressed: controller.refresh,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _TreeControlStrip(
              controller: controller,
              focusNode: focusNode,
            ),
            if (controller.branchMode && graph != null)
              BranchGraphControls(controller: controller),
            if (controller.diagramMode &&
                graph != null &&
                graph.nodes.isNotEmpty)
              const _CollapsibleTreeLegend(),
            if (graph != null &&
                (graph.limitReached ||
                    (!controller.branchMode && graph.hasMore)))
              Container(
                width: double.infinity,
                color: AppColors.goldSoft,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.medium,
                  vertical: AppSizes.small,
                ),
                child: Text(
                  controller.branchMode
                      ? AppStrings.graphBranchLimit
                      : AppStrings.graphLimitNotice,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.goldText,
                      ),
                ),
              ),
            Expanded(
              child: _buildBody(context, controller, graph, layout),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    TreeGraphController controller,
    FamilyGraph? graph,
    TreeLayoutResult? layout,
  ) {
    if (controller.loading && graph == null) {
      return const Center(child: LoadingView());
    }
    if (controller.error != null && graph == null) {
      return Center(
        child: SingleChildScrollView(
          child: ErrorRetryView(
            message: controller.error!,
            onRetry: controller.refresh,
          ),
        ),
      );
    }
    if (graph == null || graph.nodes.isEmpty || layout == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSizes.large),
          child: EmptyState(message: AppStrings.emptyTreeGraph),
        ),
      );
    }

    final branches = <int, CanvasBranchAction>{};
    for (final branch in controller.branchMarkers) {
      final expanded = controller.isBranchOpen(branch.id);
      branches[branch.rootMemberId] = (
        name: branch.name,
        expanded: expanded,
        onPressed: controller.branchBusy || (!expanded && !branch.expandable)
            ? null
            : () => controller.toggleBranch(branch),
      );
    }
    return Stack(
      children: [
        if (controller.diagramMode)
          FamilyGraphCanvas(
            layout: controller.layout!,
            focusMemberId: controller.focusMemberId,
            branchAnchorMemberId: controller.branchAnchorMemberId,
            branchActions: branches,
            onSelectNode: (node) => _openQuickSheet(context, controller, node),
          )
        else
          RefreshIndicator(
            onRefresh: controller.refresh,
            child: GenerationDirectoryView(
              layout: controller.layout!,
              focusMemberId: controller.focusMemberId,
              onSelectNode: (node) =>
                  _openQuickSheet(context, controller, node),
            ),
          ),
        if (controller.loading || controller.branchBusy)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }
}

class _TreeControlStrip extends StatelessWidget {
  const _TreeControlStrip({
    required this.controller,
    required this.focusNode,
  });

  final TreeGraphController controller;
  final FamilyGraphNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final graph = controller.graph;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.medium,
        vertical: AppSizes.small,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  avatar: const Icon(AppAssets.treeIcon, size: 16),
                  // The icon already marks the mode; a checkmark would be
                  // drawn over it as a grey circle.
                  showCheckmark: false,
                  label: const Text(AppStrings.graphModeDiagram),
                  selected: controller.diagramMode,
                  onSelected: (_) => controller.setDiagramMode(true),
                ),
                const SizedBox(width: AppSizes.small),
                ChoiceChip(
                  avatar: const Icon(AppAssets.listIcon, size: 16),
                  showCheckmark: false,
                  label: const Text(AppStrings.graphModeList),
                  selected: !controller.diagramMode,
                  onSelected: (_) => controller.setDiagramMode(false),
                ),
                const SizedBox(width: AppSizes.gap),
                ChoiceChip(
                  label: const Text(AppStrings.graphModeBranches),
                  selected: controller.branchMode,
                  onSelected: (_) => controller.setBranchMode(true),
                ),
                const SizedBox(width: AppSizes.small),
                if (controller.branchMode)
                  ActionChip(
                    label: const Text(AppStrings.graphFamilyView),
                    onPressed: () => controller.setBranchMode(false),
                  ),
                if (!controller.branchMode) ...[
                  ChoiceChip(
                    label: const Text(AppStrings.graphDirectionFamily),
                    selected: controller.direction == GraphDirection.family,
                    onSelected: (_) =>
                        controller.setDirection(GraphDirection.family),
                  ),
                  const SizedBox(width: AppSizes.small),
                  // The backend applies direction and depth only around a
                  // centre member, so these stay disabled until one is chosen.
                  ChoiceChip(
                    label: const Text(AppStrings.graphDirectionAncestors),
                    selected: controller.direction == GraphDirection.ancestors,
                    onSelected: controller.canScope
                        ? (_) =>
                            controller.setDirection(GraphDirection.ancestors)
                        : null,
                  ),
                  const SizedBox(width: AppSizes.small),
                  ChoiceChip(
                    label: const Text(AppStrings.graphDirectionDescendants),
                    selected:
                        controller.direction == GraphDirection.descendants,
                    onSelected: controller.canScope
                        ? (_) =>
                            controller.setDirection(GraphDirection.descendants)
                        : null,
                  ),
                  const SizedBox(width: AppSizes.gap),
                  PopupMenuButton<int>(
                    tooltip: AppStrings.graphDepthLabel,
                    enabled: controller.canScope,
                    onSelected: controller.setDepth,
                    itemBuilder: (_) => [
                      for (final depthOption in const [2, 3, 5, 8])
                        PopupMenuItem(
                          value: depthOption,
                          child: Text(AppStrings.graphDepthValue(depthOption)),
                        ),
                    ],
                    child: Chip(
                      avatar: const Icon(AppAssets.filterIcon, size: 16),
                      label: Text(AppStrings.graphDepthValue(controller.depth)),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (graph != null || focusNode != null) ...[
            const SizedBox(height: AppSizes.tiny),
            Wrap(
              spacing: AppSizes.small,
              runSpacing: AppSizes.tiny,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (graph != null)
                  Text(
                    AppStrings.treeMemberCount(
                      graph.nodes.length,
                      graph.edges.length,
                    ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.secondaryText,
                        ),
                  ),
                if (focusNode != null)
                  InputChip(
                    label: Text(focusNode!.fullName),
                    onDeleted: () => controller.focusOn(null),
                    deleteButtonTooltipMessage: AppStrings.clearFocusMember,
                  ),
                if (!controller.branchMode && !controller.canScope)
                  Text(
                    AppStrings.graphScopeHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.secondaryText,
                        ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CollapsibleTreeLegend extends StatefulWidget {
  const _CollapsibleTreeLegend();

  @override
  State<_CollapsibleTreeLegend> createState() => _CollapsibleTreeLegendState();
}

class _CollapsibleTreeLegendState extends State<_CollapsibleTreeLegend> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFF9F6EF),
        border: Border(bottom: BorderSide(color: Color(0xFFE5DDCE))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.medium,
                vertical: 6,
              ),
              child: Row(
                children: [
                  const Icon(
                    AppAssets.legendIcon,
                    size: 14,
                    color: AppColors.secondaryText,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      AppStrings.graphLegendToggle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.secondaryText,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  Icon(
                    _open ? AppAssets.expandLessIcon : AppAssets.expandMoreIcon,
                    size: 18,
                    color: AppColors.secondaryText,
                  ),
                ],
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.medium,
                2,
                AppSizes.medium,
                8,
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _LegendItem(
                    swatch: Container(
                      width: 18,
                      height: 2,
                      color: const Color(0xFF567360),
                    ),
                    label: AppStrings.graphLegendBloodline,
                  ),
                  const _LegendItem(
                    swatch: _DashedSwatch(color: Color(0xFF567360)),
                    label: AppStrings.graphLegendAdoptive,
                  ),
                  const _LegendItem(
                    swatch: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          AppAssets.heartIcon,
                          size: 12,
                          color: Color(0xFF9A6A2F),
                        ),
                      ],
                    ),
                    label: AppStrings.graphLegendMarriage,
                  ),
                  _LegendItem(
                    swatch: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    label: AppStrings.lifeAlive,
                  ),
                  _LegendItem(
                    swatch: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFA5A49A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    label: AppStrings.lifeDeceased,
                  ),
                  _LegendItem(
                    swatch: Container(
                      width: 14,
                      height: 10,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(
                          color: const Color(0xFFB9AB8F),
                          width: 1.3,
                        ),
                      ),
                    ),
                    label: AppStrings.graphLegendReference,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.swatch, required this.label});

  final Widget swatch;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.secondaryText,
                fontSize: 11.5,
              ),
        ),
      ],
    );
  }
}

class _DashedSwatch extends StatelessWidget {
  const _DashedSwatch({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 5, height: 2, color: color),
        const SizedBox(width: 2),
        Container(width: 5, height: 2, color: color),
        const SizedBox(width: 2),
        Container(width: 4, height: 2, color: color),
      ],
    );
  }
}

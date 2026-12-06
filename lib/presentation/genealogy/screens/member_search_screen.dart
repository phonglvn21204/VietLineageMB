import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../application/genealogy/member_search_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class MemberSearchScreen extends StatefulWidget {
  const MemberSearchScreen({
    super.key,
    required this.clanId,
    required this.treeId,
  });

  final int clanId;
  final int treeId;

  @override
  State<MemberSearchScreen> createState() => _MemberSearchScreenState();
}

class _MemberSearchScreenState extends State<MemberSearchScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _runSearch(MemberSearchController controller) {
    FocusScope.of(context).unfocus();
    controller.search(query: _query.text);
  }

  void _clearQuery(MemberSearchController controller) {
    _query.clear();
    setState(() {});
    FocusScope.of(context).unfocus();
    controller.search(query: '');
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<MemberSearchController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.searchMembersTitle),
      ),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
            children: [
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.all(AppSizes.medium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _query,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: AppStrings.searchMembersHint,
                        prefixIcon: const Icon(AppAssets.searchIcon),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_query.text.isNotEmpty)
                              IconButton(
                                tooltip: AppStrings.clearSearchTooltip,
                                icon: const Icon(AppAssets.closeIcon),
                                onPressed: () => _clearQuery(controller),
                              ),
                            IconButton(
                              tooltip: AppStrings.searchMembersTitle,
                              icon: const Icon(AppAssets.nextIcon),
                              onPressed: () => _runSearch(controller),
                            ),
                          ],
                        ),
                      ),
                      onSubmitted: (_) => _runSearch(controller),
                    ),
                    const SizedBox(height: AppSizes.small),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text(AppStrings.filterAll),
                            selected: controller.gender == null,
                            onSelected: (_) => controller.search(
                              gender: null,
                              updateGender: true,
                            ),
                          ),
                          const SizedBox(width: AppSizes.small),
                          ChoiceChip(
                            label: const Text(AppStrings.genderMale),
                            selected: controller.gender == 'MALE',
                            onSelected: (_) => controller.search(
                              gender: 'MALE',
                              updateGender: true,
                            ),
                          ),
                          const SizedBox(width: AppSizes.small),
                          ChoiceChip(
                            label: const Text(AppStrings.genderFemale),
                            selected: controller.gender == 'FEMALE',
                            onSelected: (_) => controller.search(
                              gender: 'FEMALE',
                              updateGender: true,
                            ),
                          ),
                          const SizedBox(width: AppSizes.gap),
                          ChoiceChip(
                            label: const Text(AppStrings.lifeAlive),
                            selected: controller.lifeStatus == 'ALIVE',
                            onSelected: (selected) => controller.search(
                              lifeStatus: selected ? 'ALIVE' : null,
                              updateLifeStatus: true,
                            ),
                          ),
                          const SizedBox(width: AppSizes.small),
                          ChoiceChip(
                            label: const Text(AppStrings.lifeDeceased),
                            selected: controller.lifeStatus == 'DECEASED',
                            onSelected: (selected) => controller.search(
                              lifeStatus: selected ? 'DECEASED' : null,
                              updateLifeStatus: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(child: _buildResults(context, controller)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    MemberSearchController controller,
  ) {
    if (controller.loading && controller.items.isEmpty) {
      return const Center(child: LoadingView());
    }
    if (controller.error != null && controller.items.isEmpty) {
      return Center(
        child: ErrorRetryView(
          message: controller.error!,
          onRetry: () => controller.search(),
        ),
      );
    }
    if (!controller.hasSearched) {
      return const Center(
        child: EmptyState(message: AppStrings.searchMembersStart),
      );
    }
    if (controller.items.isEmpty) {
      return const Center(
        child: EmptyState(message: AppStrings.searchMembersEmpty),
      );
    }
    return RefreshIndicator(
      onRefresh: () => controller.search(),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.medium),
        itemCount: controller.items.length + (controller.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == controller.items.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSizes.small),
              child: Center(
                child: controller.loadingMore
                    ? const LoadingView()
                    : OutlinedButton(
                        onPressed: controller.loadMore,
                        child: const Text(AppStrings.loadMore),
                      ),
              ),
            );
          }
          final item = controller.items[index];
          final subtitleParts = <String>[
            AppStrings.genderDisplay(item.gender),
            AppStrings.lifeStatusDisplay(item.lifeStatus),
            if (item.birthYear != null) '${item.birthYear}',
            if (item.hometown != null && item.hometown!.trim().isNotEmpty)
              item.hometown!.trim(),
          ];
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.small),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(AppSizes.medium),
                leading: CircleAvatar(
                  backgroundColor: item.gender == 'FEMALE'
                      ? AppColors.dangerSoft
                      : AppColors.greenSoft,
                  foregroundColor: item.gender == 'FEMALE'
                      ? AppColors.heritageRed
                      : AppColors.green,
                  child: const Icon(AppAssets.profileIcon),
                ),
                title: Text(
                  item.fullName,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                subtitle: Text(subtitleParts.join(' · ')),
                trailing: const Icon(AppAssets.nextIcon),
                onTap: () => GoRouter.maybeOf(context)?.push(
                  AppRoutes.memberDetail(widget.clanId, widget.treeId, item.id),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

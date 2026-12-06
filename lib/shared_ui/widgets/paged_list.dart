import 'package:flutter/material.dart';
import '../../application/common/paged_controller.dart';
import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';
import 'feedback_views.dart';

class PagedList<T> extends StatelessWidget {
  const PagedList(
      {super.key,
      required this.controller,
      required this.itemBuilder,
      required this.emptyText,
      this.header,
      this.matches,
      this.onRefresh,
      this.gridDelegate});
  final PagedController<T> controller;
  final Widget Function(BuildContext, T) itemBuilder;
  final String emptyText;
  final Widget? header;
  final bool Function(T)? matches;
  final Future<void> Function()? onRefresh;
  final SliverGridDelegate? gridDelegate;

  Widget _footer(bool empty) {
    if (controller.loading) return const LoadingView();
    if (controller.error case final String error) {
      return ErrorRetryView(message: error, onRetry: controller.loadNext);
    }
    if (empty && controller.last) return EmptyState(message: emptyText);
    if (!controller.last) {
      return OutlinedButton(
        onPressed: controller.loadNext,
        child: const Text(AppStrings.loadMore),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final filter = matches;
          final items = filter == null
              ? controller.items
              : controller.items.where(filter).toList();
          final headerCount = header == null ? 0 : 1;
          if (gridDelegate case final SliverGridDelegate grid) {
            return RefreshIndicator(
              onRefresh: onRefresh ?? controller.refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (header case final Widget content)
                    SliverPadding(
                      padding: const EdgeInsets.all(AppSizes.medium),
                      sliver: SliverToBoxAdapter(child: content),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    sliver: SliverGrid(
                      gridDelegate: grid,
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => itemBuilder(context, items[index]),
                        childCount: items.length,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    sliver: SliverToBoxAdapter(child: _footer(items.isEmpty)),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: onRefresh ?? controller.refresh,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.medium),
              itemCount: items.length + headerCount + 1,
              itemBuilder: (context, index) {
                if (header != null && index == 0) return header!;
                final itemIndex = index - headerCount;
                if (itemIndex < items.length) {
                  return itemBuilder(context, items[itemIndex]);
                }
                return _footer(items.isEmpty);
              },
            ),
          );
        },
      );
}

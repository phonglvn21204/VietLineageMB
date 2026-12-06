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
      this.gridDelegate,
      this.compare,
      this.emptyBuilder,
      this.groupKey,
      this.groupHeader,
      this.adaptiveGrid = false});
  final PagedController<T> controller;
  final Widget Function(BuildContext, T) itemBuilder;
  final String emptyText;
  final Widget? header;
  final bool Function(T)? matches;
  final Future<void> Function()? onRefresh;
  final SliverGridDelegate? gridDelegate;
  final bool adaptiveGrid;
  final int Function(T, T)? compare;
  final WidgetBuilder? emptyBuilder;
  final String Function(T)? groupKey;
  final Widget Function(BuildContext, String)? groupHeader;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final filter = matches;
          final items = (filter == null
                  ? controller.items
                  : controller.items.where(filter))
              .toList();
          if (compare case final comparator?) items.sort(comparator);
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
                    sliver: SliverToBoxAdapter(child: _footer(context)),
                  ),
                ],
              ),
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              final grid = adaptiveGrid &&
                  constraints.maxWidth - AppSizes.medium * 2 >=
                      AppSizes.bentoMinWidth * 2 + AppSizes.gap &&
                  MediaQuery.textScalerOf(context).scale(1) <=
                      AppSizes.bentoTextScaleLimit;
              final rows = grid ? (items.length + 1) ~/ 2 : items.length;
              return RefreshIndicator(
                onRefresh: onRefresh ?? controller.refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSizes.medium),
                  itemCount: rows + headerCount + 1,
                  itemBuilder: (context, index) {
                    if (header != null && index == 0) return header!;
                    final row = index - headerCount;
                    if (row < rows) {
                      if (!grid) {
                        final key = groupKey?.call(items[row]);
                        final child = itemBuilder(context, items[row]);
                        if (key != null &&
                            groupHeader != null &&
                            (row == 0 || groupKey!(items[row - 1]) != key)) {
                          return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [groupHeader!(context, key), child]);
                        }
                        return child;
                      }
                      final first = row * 2;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: itemBuilder(context, items[first])),
                          const SizedBox(width: AppSizes.gap),
                          Expanded(
                            child: first + 1 < items.length
                                ? itemBuilder(context, items[first + 1])
                                : const SizedBox.shrink(),
                          ),
                        ],
                      );
                    }
                    return _footer(context);
                  },
                ),
              );
            },
          );
        },
      );

  Widget _footer(BuildContext context) {
    if (controller.loading) return const LoadingView();
    if (controller.error != null) {
      return ErrorRetryView(
          message: controller.error!, onRetry: controller.loadNext);
    }
    final filter = matches;
    final empty = filter == null
        ? controller.items.isEmpty
        : !controller.items.any(filter);
    if (empty && controller.last) {
      return emptyBuilder?.call(context) ?? EmptyState(message: emptyText);
    }
    if (!controller.last) {
      return OutlinedButton(
          onPressed: controller.loadNext,
          child: const Text(AppStrings.loadMore));
    }
    return const SizedBox.shrink();
  }
}

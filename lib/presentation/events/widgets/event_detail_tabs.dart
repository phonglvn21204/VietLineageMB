import 'dart:async';

import 'package:flutter/material.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_strings.dart';

typedef EventDetailFinanceBuilder = Widget Function(
    bool owner, int tab, ValueChanged<int> onTabChanged);

class EventDetailTabs extends StatefulWidget {
  const EventDetailTabs({
    super.key,
    required this.owner,
    required this.information,
    required this.financeBuilder,
    required this.onReturnToInformation,
  });

  final bool owner;
  final Widget information;
  final EventDetailFinanceBuilder financeBuilder;
  final Future<void> Function() onReturnToInformation;

  @override
  State<EventDetailTabs> createState() => _EventDetailTabsState();
}

class _EventDetailTabsState extends State<EventDetailTabs>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 5, vsync: this);
  int _selected = 0;
  int? _financeTab;

  void _select(int index) {
    if (_selected == index) return;
    setState(() {
      _selected = index;
      if (index != 0) _financeTab = index - 1;
    });
    if (_tabs.index != index) _tabs.animateTo(index);
    if (index == 0) unawaited(widget.onReturnToInformation());
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          TabBar(
            controller: _tabs,
            isScrollable: true,
            labelColor: AppColors.green,
            unselectedLabelColor: AppColors.secondaryText,
            indicatorColor: AppColors.gold,
            onTap: _select,
            tabs: [
              const Tab(text: AppStrings.eventInformationTab),
              const Tab(text: AppStrings.financePlan),
              Tab(
                  text: widget.owner
                      ? AppStrings.financeCashTab
                      : AppStrings.financeMyCash),
              const Tab(text: AppStrings.financeExpenses),
              const Tab(text: AppStrings.financeReportTab),
            ],
          ),
          Expanded(
            child: IndexedStack(
              index: _selected == 0 ? 0 : 1,
              children: [
                widget.information,
                if (_financeTab != null)
                  KeyedSubtree(
                    key: ValueKey(widget.owner),
                    child: PrimaryScrollController.none(
                      child: widget.financeBuilder(
                        widget.owner,
                        _financeTab!,
                        (tab) => _select(tab + 1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
}

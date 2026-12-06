import 'package:flutter/material.dart';

import '../../../domain/models/family_graph.dart';
import '../../../domain/models/vietnamese_search.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class MemberPickerSheet extends StatefulWidget {
  const MemberPickerSheet({
    super.key,
    required this.title,
    required this.members,
    this.excludedMemberId,
  });

  final String title;
  final List<FamilyGraphNode> members;
  final int? excludedMemberId;

  @override
  State<MemberPickerSheet> createState() => _MemberPickerSheetState();
}

class _MemberPickerSheetState extends State<MemberPickerSheet> {
  final _query = TextEditingController();
  String _folded = '';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.members.where((member) {
      if (widget.excludedMemberId != null &&
          member.id == widget.excludedMemberId) {
        return false;
      }
      if (_folded.isEmpty) {
        return true;
      }
      return VietnameseSearch.fold(member.fullName).contains(_folded);
    }).toList(growable: false);

    return SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Padding(
          padding: EdgeInsets.only(
            left: AppSizes.medium,
            right: AppSizes.medium,
            top: AppSizes.medium,
            bottom: MediaQuery.viewInsetsOf(context).bottom + AppSizes.medium,
          ),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.65,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(AppAssets.closeIcon),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.small),
                TextField(
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(AppAssets.searchIcon),
                    hintText: AppStrings.searchMembersHint,
                    suffixIcon: _query.text.isNotEmpty
                        ? IconButton(
                            tooltip: AppStrings.clearSearchTooltip,
                            icon: const Icon(AppAssets.closeIcon),
                            onPressed: () {
                              _query.clear();
                              setState(() => _folded = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _folded = VietnameseSearch.fold(value);
                    });
                  },
                ),
                const SizedBox(height: AppSizes.small),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: EmptyState(
                            message: AppStrings.searchMembersEmpty,
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, color: AppColors.border),
                          itemBuilder: (_, index) {
                            final member = filtered[index];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: member.gender == 'FEMALE'
                                    ? AppColors.dangerSoft
                                    : AppColors.greenSoft,
                                foregroundColor: member.gender == 'FEMALE'
                                    ? AppColors.heritageRed
                                    : AppColors.green,
                                child: const Icon(AppAssets.profileIcon),
                              ),
                              title: Text(member.fullName),
                              subtitle: Text(
                                [
                                  AppStrings.genderDisplay(member.gender),
                                  if (member.lifespanLabel.isNotEmpty)
                                    member.lifespanLabel,
                                ].join(' · '),
                              ),
                              onTap: () => Navigator.of(context).pop(member),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

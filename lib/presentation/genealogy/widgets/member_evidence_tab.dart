import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../domain/models/family_member_detail.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class MemberEvidenceTab extends StatefulWidget {
  const MemberEvidenceTab({
    super.key,
    required this.items,
    required this.hasMore,
    required this.loadingMore,
    required this.onLoadMore,
    required this.onFetchDownloadUrl,
    this.onRefresh,
  });

  final List<SourceEvidence> items;
  final bool hasMore;
  final bool loadingMore;
  final VoidCallback onLoadMore;
  final Future<String?> Function(int evidenceId) onFetchDownloadUrl;
  final Future<void> Function()? onRefresh;

  @override
  State<MemberEvidenceTab> createState() => _MemberEvidenceTabState();
}

class _MemberEvidenceTabState extends State<MemberEvidenceTab> {
  int? _openingId;

  Future<void> _openUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || !['http', 'https'].contains(uri.scheme)) {
      _showFailed();
      return;
    }
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        _showFailed();
      }
    } catch (_) {
      if (mounted) {
        _showFailed();
      }
    }
  }

  Future<void> _openEvidenceFile(SourceEvidence item) async {
    if (_openingId != null) {
      return;
    }
    setState(() => _openingId = item.id);
    try {
      final url = await widget.onFetchDownloadUrl(item.id);
      if (!mounted) {
        return;
      }
      if (url == null) {
        _showFailed();
        return;
      }
      await _openUrl(url);
    } finally {
      if (mounted) {
        setState(() => _openingId = null);
      }
    }
  }

  void _showFailed() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.evidenceOpenFailed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (widget.items.isEmpty) {
      content = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.large),
        children: const [
          SizedBox(height: AppSizes.section),
          EmptyState(message: AppStrings.evidenceEmpty),
        ],
      );
    } else {
      content = ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.medium),
        itemCount: widget.items.length + (widget.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == widget.items.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSizes.small),
              child: Center(
                child: widget.loadingMore
                    ? const LoadingView()
                    : OutlinedButton(
                        onPressed: widget.onLoadMore,
                        child: const Text(AppStrings.loadMore),
                      ),
              ),
            );
          }
          final item = widget.items[index];
          final hasLink =
              item.sourceUrl != null && item.sourceUrl!.trim().isNotEmpty;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.gap),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.medium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(AppAssets.evidenceIcon,
                            color: AppColors.green),
                        const SizedBox(width: AppSizes.small),
                        Expanded(
                          child: Text(
                            item.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.small),
                    Wrap(
                      spacing: AppSizes.small,
                      runSpacing: AppSizes.tiny,
                      children: [
                        if (item.sourceType != null &&
                            item.sourceType!.trim().isNotEmpty)
                          Chip(label: Text(item.sourceType!)),
                        Chip(
                          label: Text(
                              AppStrings.visibilityDisplay(item.visibility)),
                        ),
                        if (item.hasVerifiedFile)
                          const Chip(
                            avatar: Icon(AppAssets.checkIcon, size: 16),
                            label: Text(AppStrings.evidenceVerifiedFile),
                          ),
                      ],
                    ),
                    if (item.description != null &&
                        item.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSizes.small),
                      Text(item.description!.trim()),
                    ],
                    if (hasLink || item.hasVerifiedFile) ...[
                      const SizedBox(height: AppSizes.gap),
                      Wrap(
                        spacing: AppSizes.small,
                        runSpacing: AppSizes.small,
                        children: [
                          if (hasLink)
                            OutlinedButton.icon(
                              onPressed: () => _openUrl(item.sourceUrl!.trim()),
                              icon: const Icon(AppAssets.openExternalIcon),
                              label: const Text(AppStrings.evidenceOpenLink),
                            ),
                          if (item.hasVerifiedFile)
                            FilledButton.tonalIcon(
                              onPressed: _openingId == item.id
                                  ? null
                                  : () => _openEvidenceFile(item),
                              icon: const Icon(AppAssets.evidenceIcon),
                              label: Text(
                                _openingId == item.id
                                    ? AppStrings.evidenceOpeningFile
                                    : AppStrings.evidenceDownloadFile,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      );
    }
    if (widget.onRefresh == null) {
      return content;
    }
    return RefreshIndicator(
      onRefresh: widget.onRefresh!,
      child: content,
    );
  }
}

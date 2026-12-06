import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../application/clans/join_clan_controller.dart';
import '../../../domain/models/invitation.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/validation_utils.dart';
import '../../../shared_ui/widgets/app_button.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class JoinClanScreen extends StatefulWidget {
  const JoinClanScreen({super.key});

  @override
  State<JoinClanScreen> createState() => _JoinClanScreenState();
}

class _JoinClanScreenState extends State<JoinClanScreen> {
  final _inviteForm = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    if (_inviteForm.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    await context.read<JoinClanController>().lookupCode(_code.text);
  }

  Future<void> _accept(String inviteCode) async {
    final clanId = await context.read<JoinClanController>().accept(inviteCode);
    if (!mounted || clanId == null) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.inviteAccepted)),
    );
    GoRouter.maybeOf(context)?.go(AppRoutes.workspace(clanId));
  }

  Future<void> _decline(String inviteCode) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.declineInviteConfirmTitle),
        content: const Text(AppStrings.declineInviteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.declineInvite),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) {
      return;
    }
    final ok = await context.read<JoinClanController>().decline(inviteCode);
    if (!mounted || !ok) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.inviteDeclined)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JoinClanController>();
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.joinClan)),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: RefreshIndicator(
            onRefresh: controller.loadInvitations,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.page),
              children: [
                if (controller.actionError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                    ),
                    child: Text(
                      controller.actionError!,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                  const SizedBox(height: AppSizes.medium),
                ],
                if (controller.notice != null) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    decoration: BoxDecoration(
                      color: AppColors.greenSoft,
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                    ),
                    child: Text(
                      controller.notice!,
                      style: const TextStyle(color: AppColors.green),
                    ),
                  ),
                  const SizedBox(height: AppSizes.medium),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    child: Form(
                      key: _inviteForm,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            AppStrings.joinByInviteTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSizes.tiny),
                          const Text(AppStrings.joinByInviteHint),
                          const SizedBox(height: AppSizes.medium),
                          TextFormField(
                            controller: _code,
                            enabled: !controller.busy,
                            textCapitalization: TextCapitalization.characters,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _lookup(),
                            decoration: const InputDecoration(
                              labelText: AppStrings.inviteCodeLabel,
                              prefixIcon: Icon(AppAssets.keyIcon),
                            ),
                            validator: ValidationUtils.inviteCode,
                          ),
                          const SizedBox(height: AppSizes.gap),
                          AppButton(
                            label: AppStrings.lookupInvite,
                            busy: controller.busy,
                            onPressed: _lookup,
                          ),
                          if (controller.found != null) ...[
                            const SizedBox(height: AppSizes.medium),
                            _InvitationTile(
                              invitation: controller.found!,
                              busy: controller.busy,
                              onAccept: () =>
                                  _accept(controller.found!.inviteCode),
                              onDecline: () =>
                                  _decline(controller.found!.inviteCode),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.medium),
                _PendingInvitationsSection(
                  controller: controller,
                  onAccept: _accept,
                  onDecline: _decline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PendingInvitationsSection extends StatelessWidget {
  const _PendingInvitationsSection({
    required this.controller,
    required this.onAccept,
    required this.onDecline,
  });

  final JoinClanController controller;
  final Future<void> Function(String code) onAccept;
  final Future<void> Function(String code) onDecline;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.myPendingInvitations,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSizes.small),
            if (controller.loadingInvitations)
              const LoadingView()
            else if (controller.listError != null)
              ErrorRetryView(
                message: controller.listError!,
                onRetry: controller.loadInvitations,
              )
            else if (controller.invitations.isEmpty)
              const Text(AppStrings.noPendingInvitations)
            else
              Column(
                children: controller.invitations
                    .map(
                      (invitation) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSizes.small),
                        child: _InvitationTile(
                          invitation: invitation,
                          busy: controller.busy,
                          onAccept: () => onAccept(invitation.inviteCode),
                          onDecline: () => onDecline(invitation.inviteCode),
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _InvitationTile extends StatelessWidget {
  const _InvitationTile({
    required this.invitation,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final ClanInvitation invitation;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(AppSizes.medium),
        decoration: BoxDecoration(
          color: AppColors.goldSoft,
          borderRadius: BorderRadius.circular(AppSizes.radius),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.inviteClanLabel(invitation.clanId),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSizes.tiny),
            Text(AppStrings.inviteCodeDisplay(invitation.inviteCode)),
            Text(AppStrings.invitationStatus(invitation.status)),
            if (invitation.isPending) ...[
              const SizedBox(height: AppSizes.small),
              Wrap(
                spacing: AppSizes.small,
                runSpacing: AppSizes.small,
                children: [
                  FilledButton(
                    onPressed: busy ? null : onAccept,
                    child: const Text(AppStrings.acceptInvite),
                  ),
                  OutlinedButton(
                    onPressed: busy ? null : onDecline,
                    child: const Text(AppStrings.declineInvite),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../application/donations/bank_hub_controller.dart';
import '../../../domain/models/bank_hub.dart';
import '../../../domain/repositories/bank_hub_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/app_section.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';

class BankHubScreen extends StatefulWidget {
  const BankHubScreen({super.key, required this.repository});
  final BankHubRepository repository;

  @override
  State<BankHubScreen> createState() => _BankHubScreenState();
}

class _BankHubScreenState extends State<BankHubScreen>
    with WidgetsBindingObserver {
  late final BankHubController controller;
  Timer? _timer;
  DateTime? _started;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller = BankHubController(widget.repository);
    unawaited(_reload());
  }

  Future<void> _reload() async {
    await controller.open();
    _schedule();
  }

  void _schedule() {
    if (!mounted) return;
    _timer?.cancel();
    if (controller.status?.state == 'PENDING' &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _started ??= DateTime.now();
      _timer = Timer.periodic(const Duration(seconds: 8), (_) {
        if (!mounted ||
            ModalRoute.of(context)?.isCurrent != true ||
            !controller.active ||
            controller.status?.state != 'PENDING' ||
            DateTime.now().difference(_started!) >=
                const Duration(minutes: 10)) {
          _timer?.cancel();
          return;
        }
        if (!controller.busy) unawaited(controller.open());
      });
    } else {
      _started = null;
    }
  }

  Future<void> _link(BankLinkPurpose purpose, {int? accountId}) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text(AppStrings.bankPurpose(purpose.wire)),
              content: const Text(AppStrings.bankExternalConfirm),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text(AppStrings.cancel)),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text(AppStrings.confirm)),
              ],
            ));
    if (!mounted || yes != true) return;
    await controller.link(purpose, accountId: accountId);
    if (mounted) _schedule();
  }

  Future<void> _continue() async {
    if (!controller.canContinue) return;
    try {
      final uri = controller.hosted!.url;
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.bankLaunchError)));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    if (mounted &&
        state == AppLifecycleState.resumed &&
        ModalRoute.of(context)?.isCurrent == true) {
      unawaited(_reload());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.bankManagement)),
        body: SafeArea(
            child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final status = controller.status;
            if (status == null) {
              return controller.busy
                  ? const LoadingView()
                  : ErrorRetryView(
                      message: controller.error ?? AppStrings.forbidden,
                      onRetry: _reload);
            }
            return PagedList<BankHubAccount>(
              controller: controller.accounts,
              emptyText: AppStrings.bankNoAccounts,
              header: AppSection(title: AppStrings.bankManagement, children: [
                Text(AppStrings.financeEnvironment(status.environment)),
                Text(AppStrings.bankState(status.state)),
                if (!status.enabled) const Text(AppStrings.bankDisabled),
                if (status.authorizationRequired)
                  const Text(AppStrings.bankAuthorization),
                if (status.state == 'PENDING') ...[
                  if (status.pendingUntil != null)
                    Text(AppStrings.donationDeadline(status.pendingUntil!
                        .toUtc()
                        .add(const Duration(hours: 7))
                        .toIso8601String()
                        .split('.')
                        .first
                        .replaceFirst('T', ' '))),
                  if (controller.canContinue)
                    FilledButton(
                        onPressed: controller.busy ? null : _continue,
                        child: const Text(AppStrings.bankContinue))
                  else
                    const Text(AppStrings.bankPendingLost),
                ],
                if (controller.error != null) Text(controller.error!),
                if (controller.busy) const LoadingView(),
                OutlinedButton(
                    onPressed: controller.busy ? null : _reload,
                    child: const Text(AppStrings.donationCheck)),
                FilledButton(
                    onPressed: controller.canChange
                        ? () => _link(BankLinkPurpose.link)
                        : null,
                    child: Text(
                        AppStrings.bankPurpose(BankLinkPurpose.link.wire))),
              ]),
              itemBuilder: (context, item) =>
                  AppSection(title: item.bankCode, children: [
                Text(item.maskedAccountNumber),
                Text(item.holderName),
                Text(AppStrings.bankState(item.state)),
                if (!item.authorizedByCurrentOwner)
                  const Text(AppStrings.bankAuthorization),
                OutlinedButton(
                    onPressed: controller.canChange
                        ? () => controller.refresh(item)
                        : null,
                    child: const Text(AppStrings.bankSync)),
                if (item.state == 'ACTIVE' && item.authorizedByCurrentOwner)
                  OutlinedButton(
                      onPressed: controller.canChange
                          ? () =>
                              _link(BankLinkPurpose.unlink, accountId: item.id)
                          : null,
                      child: Text(
                          AppStrings.bankPurpose(BankLinkPurpose.unlink.wire))),
                if (item.state != 'ACTIVE' || !item.authorizedByCurrentOwner)
                  OutlinedButton(
                      onPressed: controller.canChange
                          ? () => _link(BankLinkPurpose.reactivate,
                              accountId: item.id)
                          : null,
                      child: Text(AppStrings.bankPurpose(
                          BankLinkPurpose.reactivate.wire))),
                const SizedBox(height: AppSizes.small),
              ]),
            );
          },
        )),
      );
}

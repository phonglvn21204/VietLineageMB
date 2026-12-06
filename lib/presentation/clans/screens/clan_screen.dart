import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_routes.dart';
import '../../../application/auth/auth_controller.dart';
import '../../../application/common/paged_controller.dart';
import '../../../domain/models/clan.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../widgets/clan_header.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../auth/widgets/confirm_logout.dart';
import '../widgets/clan_card.dart';

class ClanScreen extends StatefulWidget {
  const ClanScreen({super.key, this.selectionNotice, this.openEvents = false});
  final String? selectionNotice;
  final bool openEvents;

  @override
  State<ClanScreen> createState() => _ClanScreenState();
}

class _ClanScreenState extends State<ClanScreen> {
  bool _covered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The /clans page outlives the join screen and every clan workspace, so
    // its list is reloaded each time it is shown again: a clan joined in the
    // meantime must appear.
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    if (!current) {
      _covered = true;
    } else if (_covered) {
      _covered = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<PagedController<Clan>>().refresh();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectionNotice = widget.selectionNotice;
    final auth = context.watch<AuthController>();
    final controller = context.read<PagedController<Clan>>();
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.chooseClan), actions: [
        IconButton(
            tooltip: AppStrings.logout,
            onPressed: auth.busy ? null : () => confirmLogout(context),
            icon: const Icon(AppAssets.logoutIcon)),
      ]),
      body: SafeArea(
          child: PagedList<Clan>(
        controller: controller,
        emptyText: AppStrings.noClans,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClanHeader(name: auth.account?.fullName ?? ''),
            if (selectionNotice == 'unavailable')
              const Text(AppStrings.savedClanUnavailable),
            if (selectionNotice == 'retry')
              const Text(AppStrings.savedClanRetry),
            const SizedBox(height: AppSizes.small),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.joinClan),
              icon: const Icon(AppAssets.addCircleIcon),
              label: const Text(AppStrings.joinClan),
            ),
            const SizedBox(height: AppSizes.small),
          ],
        ),
        itemBuilder: (context, clan) => ClanCard(
            clan: clan,
            onTap: () => context.go(widget.openEvents
                ? AppRoutes.workspaceEvents(clan.id)
                : AppRoutes.workspace(clan.id))),
      )),
    );
  }
}

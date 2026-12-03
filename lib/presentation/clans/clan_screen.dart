import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../application/auth_controller.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';
import '../../shared_ui/paged_list.dart';

class ClanScreen extends StatelessWidget {
  const ClanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final repo = context.read<WorkspaceRepository>();
    return Scaffold(
      appBar: AppBar(title: const Text('Chọn dòng họ'), actions: [
        IconButton(tooltip: 'Đăng xuất', onPressed: auth.busy ? null : auth.logout,
          icon: const Icon(Icons.logout)),
      ]),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Text('Xin chào, ${auth.account?.fullName ?? ''}',
            style: Theme.of(context).textTheme.titleLarge)),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Text('Chọn dòng họ để vào không gian gia phả.')),
        Expanded(child: PagedList<Clan>(load: repo.clans, emptyText: 'Chưa có dòng họ để hiển thị.',
          itemBuilder: (context, clan) => Card(child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.groups_outlined)),
            title: Text(clan.name), subtitle: clan.description == null ? null :
              Text(clan.description!, maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/clans/${clan.id}'),
          )))),
      ]),
    );
  }
}

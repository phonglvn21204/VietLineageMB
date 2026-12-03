import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../api_client/api_error.dart';
import '../../application/auth_controller.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';
import '../../shared_ui/paged_list.dart';

class WorkspaceScreen extends StatefulWidget {
  const WorkspaceScreen({super.key, required this.clanId});
  final int clanId;
  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  late Future<Clan> _clan;
  int _index = 0;
  @override
  void initState() {
    super.initState();
    _clan = context.read<WorkspaceRepository>().clan(widget.clanId);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<WorkspaceRepository>();
    final auth = context.watch<AuthController>();
    return FutureBuilder<Clan>(future: _clan, builder: (context, snapshot) {
      final clan = snapshot.data;
      return Scaffold(
        appBar: AppBar(title: Text(clan?.name ?? 'Không gian dòng họ'),
          leading: IconButton(tooltip: 'Đổi dòng họ', icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go('/clans'))),
        body: snapshot.connectionState != ConnectionState.done
          ? const Center(child: CircularProgressIndicator())
          : snapshot.hasError || clan == null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
              mainAxisSize: MainAxisSize.min, children: [
                Text(displayError(snapshot.error ?? StateError('Missing clan'))),
                FilledButton(onPressed: () => setState(() => _clan = repo.clan(widget.clanId)),
                  child: const Text('Thử lại')),
              ])))
            : IndexedStack(index: _index, children: [
              ListView(padding: const EdgeInsets.all(20), children: [
                Text(clan.name, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(clan.description ?? 'Không gian lưu giữ ký ức dòng họ.'),
                const SizedBox(height: 24),
                Card(child: ListTile(leading: const Icon(Icons.account_tree_outlined),
                  title: const Text('Cây gia phả'), trailing: const Icon(Icons.chevron_right),
                  onTap: () => setState(() => _index = 1))),
                Card(child: ListTile(leading: const Icon(Icons.event_outlined),
                  title: const Text('Sự kiện'), trailing: const Icon(Icons.chevron_right),
                  onTap: () => setState(() => _index = 2))),
              ]),
              PagedList<FamilyTree>(key: ValueKey('trees-${clan.id}'),
                load: (page) => repo.trees(clan.id, page),
                emptyText: 'Chưa có cây gia phả.',
                itemBuilder: (_, tree) => Card(child: ListTile(
                  leading: const Icon(Icons.account_tree_outlined), title: Text(tree.name),
                  subtitle: Text(tree.description ?? 'Cây gia phả #${tree.id}')))),
              PagedList<ClanEvent>(key: ValueKey('events-${clan.id}'),
                load: (page) => repo.events(clan.id, page), emptyText: 'Chưa có sự kiện.',
                itemBuilder: (_, event) => Card(child: ListTile(
                  leading: const Icon(Icons.event_outlined), title: Text(event.name),
                  subtitle: Text([event.startTime?.replaceFirst('T', ' '), event.status]
                    .whereType<String>().join(' · '))))),
              ListView(padding: const EdgeInsets.all(20), children: [
                const CircleAvatar(radius: 32, child: Icon(Icons.person_outline, size: 32)),
                const SizedBox(height: 16),
                Text(auth.account?.fullName ?? '', textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge),
                Text(auth.account?.email ?? '', textAlign: TextAlign.center),
                const SizedBox(height: 24),
                OutlinedButton(onPressed: auth.busy ? null : auth.logout,
                  child: const Text('Đăng xuất')),
              ]),
            ]),
        bottomNavigationBar: clan == null || snapshot.hasError ? null : NavigationBar(
          selectedIndex: _index, onDestinationSelected: (index) => setState(() => _index = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Trang chủ'),
            NavigationDestination(icon: Icon(Icons.account_tree_outlined), label: 'Gia phả'),
            NavigationDestination(icon: Icon(Icons.event_outlined), label: 'Sự kiện'),
            NavigationDestination(icon: Icon(Icons.person_outline), label: 'Tài khoản'),
          ]),
      );
    });
  }
}

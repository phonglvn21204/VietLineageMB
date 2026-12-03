import 'package:flutter/material.dart';
import '../../../domain/models/clan.dart';
import '../../../shared_ui/constants/app_assets.dart';

class ClanCard extends StatelessWidget {
  const ClanCard({super.key, required this.clan, required this.onTap});
  final Clan clan;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(child: ListTile(
    leading: const CircleAvatar(child: Icon(AppAssets.clanIcon)),
    title: Text(clan.name),
    subtitle: clan.description == null ? null :
      Text(clan.description!, maxLines: 2, overflow: TextOverflow.ellipsis),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  ));
}

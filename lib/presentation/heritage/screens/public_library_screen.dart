import 'package:flutter/material.dart';

import '../../../application/common/paged_controller.dart';
import '../../../domain/repositories/member_tools_repository.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import 'member_library_screen.dart';

class PublicLibraryScreen extends StatefulWidget {
  const PublicLibraryScreen(
      {super.key, required this.albums, required this.openAlbum});

  final PagedController<PublicAlbum> Function() albums;
  final PagedController<ClanMedia> Function(int) openAlbum;

  @override
  State<PublicLibraryScreen> createState() => _PublicLibraryScreenState();
}

class _PublicLibraryScreenState extends State<PublicLibraryScreen> {
  late final _albums = widget.albums();

  @override
  void dispose() {
    _albums.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.publicPhotoLibrary)),
        body: SafeArea(
            child: PagedList<PublicAlbum>(
          controller: _albums,
          emptyText: AppStrings.noAlbums,
          itemBuilder: (context, album) => Card(
              child: ListTile(
            title: Text(album.name),
            subtitle:
                album.description == null ? null : Text(album.description!),
            trailing: const Icon(AppAssets.nextIcon),
            onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(
              builder: (_) => AlbumScreen(
                  album: album, openMedia: () => widget.openAlbum(album.id)),
            )),
          )),
        )),
      );
}

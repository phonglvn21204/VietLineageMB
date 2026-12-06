import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_routes.dart';
import '../../../application/common/paged_controller.dart';
import '../../../application/member_tools/member_tools_controller.dart';
import '../../../domain/repositories/member_tools_repository.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../../shared_ui/widgets/heritage_banner.dart';
import '../../../shared_ui/widgets/workspace_heading.dart';
import 'add_album_photo_screen.dart';
import 'album_gallery_screen.dart';
import 'create_album_screen.dart';

class MemberLibraryScreen extends StatefulWidget {
  const MemberLibraryScreen(
      {super.key, required this.tools, required this.canCreateAlbum});

  final MemberToolsController tools;
  final Future<bool> Function() canCreateAlbum;

  @override
  State<MemberLibraryScreen> createState() => _MemberLibraryScreenState();
}

class _MemberLibraryScreenState extends State<MemberLibraryScreen> {
  String _keyword = '';
  late Future<bool> _albumAccess = widget.canCreateAlbum();
  late Future<bool> _restorationAccess = widget.tools.canRestore();
  final _searchField = TextEditingController();
  late final _albums = PagedController<ClanAlbum>(
    (page) => widget.tools.albums(page, _keyword),
  )..start();

  @override
  void dispose() {
    _searchField.dispose();
    _albums.dispose();
    super.dispose();
  }

  void _search(String value) {
    final keyword = value.trim();
    if (keyword == _keyword) return;
    setState(() => _keyword = keyword);
    _albums.refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _albumAccess = widget.canCreateAlbum();
      _restorationAccess = widget.tools.canRestore();
    });
    await _albums.refresh();
  }

  Future<void> _createAlbum() async {
    final album = await Navigator.of(context).push<ClanAlbum>(MaterialPageRoute(
      builder: (_) => CreateAlbumScreen(tools: widget.tools),
    ));
    if (!mounted || album == null) return;
    _searchField.clear();
    setState(() => _keyword = '');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.albumCreated)),
    );
    await _albums.refresh();
  }

  Future<void> _openAlbum(ClanAlbum album) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => AlbumScreen(
        tools: widget.tools,
        album: (id: album.id, name: album.name, description: album.description),
        openMedia: () => widget.tools.openAlbum(album.id),
        onChanged: () => _albums.refresh(),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.photoLibrary)),
        body: SafeArea(
          child: PagedList<ClanAlbum>(
            controller: _albums,
            onRefresh: _refresh,
            adaptiveGrid: true,
            emptyText: _keyword.isEmpty
                ? AppStrings.noAlbums
                : AppStrings.noMatchingAlbums,
            header: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const WorkspaceHeading(
                    title: AppStrings.photoLibrary,
                    description: AppStrings.memberLibraryIntro,
                    icon: AppAssets.libraryIcon,
                  ),
                  const SizedBox(height: AppSizes.gap),
                  const HeritageBanner(
                    asset: AppAssets.ceremonyPhoto02,
                    sourceAspectRatio: AppSizes.ceremonyPhotoRatio,
                  ),
                  const SizedBox(height: AppSizes.small),
                  const Text(AppStrings.heritageIllustration),
                  const SizedBox(height: AppSizes.gap),
                  FutureBuilder<bool>(
                    future: _albumAccess,
                    builder: (context, snapshot) =>
                        snapshot.connectionState == ConnectionState.done &&
                                snapshot.data == true
                            ? FilledButton(
                                onPressed: _createAlbum,
                                child: const Text(AppStrings.albumCreate),
                              )
                            : const SizedBox.shrink(),
                  ),
                  FutureBuilder<bool>(
                    future: _restorationAccess,
                    builder: (context, snapshot) =>
                        snapshot.connectionState == ConnectionState.done &&
                                snapshot.data == true
                            ? OutlinedButton.icon(
                                icon: const Icon(AppAssets.restorePhotoIcon),
                                label: const Text(AppStrings.restorePhoto),
                                onPressed: () => context.push<void>(
                                    AppRoutes.restoration(widget.tools.clanId)),
                              )
                            : const SizedBox.shrink(),
                  ),
                  TextField(
                    controller: _searchField,
                    maxLength: 100,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: AppStrings.albumSearch,
                      counterText: '',
                      prefixIcon: const Icon(AppAssets.searchIcon),
                      suffixIcon: _searchField.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: AppStrings.clearSearch,
                              icon: const Icon(AppAssets.clearSearchIcon),
                              onPressed: () {
                                _searchField.clear();
                                _search('');
                                setState(() {});
                              },
                            ),
                    ),
                  ),
                ]),
            itemBuilder: (context, album) => Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _openAlbum(album),
                child: Column(children: [
                  if (album.cover case final Uri cover)
                    AspectRatio(
                        aspectRatio: 2,
                        child: _NetworkPhoto(uri: cover, fit: BoxFit.cover))
                  else
                    const ColoredBox(
                      color: AppColors.goldSoft,
                      child: SizedBox(
                        width: double.infinity,
                        height: AppSizes.logoHeight,
                        child: Icon(
                          AppAssets.libraryIcon,
                          color: AppColors.goldText,
                          size: AppSizes.brandIcon,
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(AppSizes.gap),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          album.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSizes.small),
                        Text(AppStrings.photoCount(album.count)),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

class AlbumScreen extends StatefulWidget {
  const AlbumScreen(
      {super.key,
      this.tools,
      required this.album,
      required this.openMedia,
      this.onChanged});

  final MemberToolsController? tools;
  final PublicAlbum album;
  final PagedController<ClanMedia> Function() openMedia;
  final VoidCallback? onChanged;

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  late final _media = widget.openMedia();

  @override
  void dispose() {
    _media.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final tools = widget.tools;
    if (tools == null) return;
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) =>
          AddAlbumPhotoScreen(tools: tools, albumId: widget.album.id),
    ));
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.mediaUploaded)),
      );
      widget.onChanged?.call();
      await _media.refresh();
    }
  }

  Future<void> _open(ClanMedia item) async {
    final uri = item.url;
    if (uri == null) return;
    if (item.isImage) {
      final photos = _media.items
          .where((asset) => asset.isImage && asset.url != null)
          .toList();
      final initialIndex = photos.indexWhere((asset) => asset.id == item.id);
      if (initialIndex < 0) return;
      await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) =>
            AlbumGalleryScreen(photos: photos, initialIndex: initialIndex),
      ));
    } else {
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
      } catch (_) {
        // Opening an external app can fail even for a valid URL.
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(AppStrings.mediaUnavailable)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final grid = MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    return Scaffold(
      appBar: AppBar(title: Text(widget.album.name), actions: [
        if (widget.tools != null)
          IconButton(
            tooltip: AppStrings.mediaAddPhoto,
            icon: const Icon(AppAssets.photoIcon),
            onPressed: _addPhoto,
          ),
      ]),
      body: SafeArea(
        child: PagedList<ClanMedia>(
          controller: _media,
          emptyText: AppStrings.emptyAlbum,
          gridDelegate: grid
              ? const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: AppSizes.albumTileMaxWidth,
                  mainAxisExtent: AppSizes.albumTileHeight,
                  crossAxisSpacing: AppSizes.small,
                  mainAxisSpacing: AppSizes.small,
                )
              : null,
          header: widget.album.description == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.gap),
                  child: Text(widget.album.description!),
                ),
          itemBuilder: (context, item) => Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: item.url == null ? null : () => _open(item),
              child: Column(children: [
                if (grid)
                  Expanded(
                    child: SizedBox.expand(
                      child: item.isImage
                          ? _NetworkPhoto(uri: item.url, fit: BoxFit.cover)
                          : const Center(child: Icon(AppAssets.libraryIcon)),
                    ),
                  )
                else if (item.isImage)
                  AspectRatio(
                      aspectRatio: 4 / 3,
                      child: _NetworkPhoto(uri: item.url, fit: BoxFit.cover)),
                if (grid)
                  Padding(
                    padding: const EdgeInsets.all(AppSizes.small),
                    child: Text(
                      item.caption ??
                          (item.isImage
                              ? AppStrings.originalPhoto
                              : AppStrings.mediaFile),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                else
                  ListTile(
                    title: Text(item.caption ??
                        (item.isImage
                            ? AppStrings.originalPhoto
                            : AppStrings.mediaFile)),
                    trailing: item.url == null
                        ? null
                        : const Icon(AppAssets.nextIcon),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _NetworkPhoto extends StatelessWidget {
  const _NetworkPhoto({required this.uri, this.fit = BoxFit.contain});

  final Uri? uri;
  final BoxFit fit;

  Widget _unavailable() => const ColoredBox(
        color: AppColors.greenSoft,
        child: Center(
            child: Padding(
          padding: EdgeInsets.all(AppSizes.small),
          child: Text(AppStrings.mediaUnavailable, textAlign: TextAlign.center),
        )),
      );

  @override
  Widget build(BuildContext context) {
    final source = uri;
    if (source == null) return _unavailable();
    return Image.network(source.toString(),
        fit: fit, errorBuilder: (_, __, ___) => _unavailable());
  }
}

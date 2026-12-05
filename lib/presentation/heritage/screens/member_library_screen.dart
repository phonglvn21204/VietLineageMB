import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_routes.dart';
import '../../../application/common/paged_controller.dart';
import '../../../application/member_tools/member_tools_controller.dart';
import '../../../domain/repositories/member_tools_repository.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../../shared_ui/widgets/heritage_banner.dart';
import '../../../shared_ui/widgets/workspace_heading.dart';
import 'create_album_screen.dart';

class MemberLibraryScreen extends StatefulWidget {
  const MemberLibraryScreen({super.key, required this.tools});

  final MemberToolsController tools;

  @override
  State<MemberLibraryScreen> createState() => _MemberLibraryScreenState();
}

class _MemberLibraryScreenState extends State<MemberLibraryScreen> {
  String _keyword = '';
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

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.photoLibrary)),
        body: SafeArea(
          child: PagedList<ClanAlbum>(
            controller: _albums,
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
                  FilledButton(
                    onPressed: _createAlbum,
                    child: const Text(AppStrings.albumCreate),
                  ),
                  const SizedBox(height: AppSizes.small),
                  OutlinedButton.icon(
                    icon: const Icon(AppAssets.restorePhotoIcon),
                    label: const Text(AppStrings.restorePhoto),
                    onPressed: () => context
                        .push<void>(AppRoutes.restoration(widget.tools.clanId)),
                  ),
                  const SizedBox(height: AppSizes.gap),
                  TextField(
                    controller: _searchField,
                    maxLength: 100,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _search,
                    decoration: const InputDecoration(
                      hintText: AppStrings.albumSearch,
                      prefixIcon: Icon(AppAssets.searchIcon),
                    ),
                  ),
                ]),
            itemBuilder: (context, album) => Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(
                  builder: (_) => AlbumScreen(
                      tools: widget.tools,
                      album: (
                        id: album.id,
                        name: album.name,
                        description: album.description
                      ),
                      openMedia: () => widget.tools.openAlbum(album.id)),
                )),
                child: Column(children: [
                  if (album.cover case final Uri cover)
                    AspectRatio(
                        aspectRatio: 2,
                        child: _NetworkPhoto(uri: cover, fit: BoxFit.cover)),
                  ListTile(
                    title: Text(album.name),
                    subtitle: Text(AppStrings.photoCount(album.count)),
                    trailing: const Icon(AppAssets.nextIcon),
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
      {super.key, this.tools, required this.album, required this.openMedia});

  final MemberToolsController? tools;
  final PublicAlbum album;
  final PagedController<ClanMedia> Function() openMedia;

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
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) =>
          _AddAlbumPhoto(tools: widget.tools!, albumId: widget.album.id),
    ));
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.mediaUploaded)),
      );
      await _media.refresh();
    }
  }

  Future<void> _open(ClanMedia item) async {
    final uri = item.url;
    if (uri == null) return;
    if (item.isImage) {
      await Navigator.of(context).push<void>(MaterialPageRoute(
          builder: (_) => Scaffold(
                appBar: AppBar(
                    title: Text(item.caption ?? AppStrings.photoLibrary)),
                body: SafeArea(
                    child: InteractiveViewer(
                        child: Center(child: _NetworkPhoto(uri: uri)))),
              )));
    } else {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(AppStrings.mediaUnavailable)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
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
                  if (item.isImage && item.url != null)
                    AspectRatio(
                        aspectRatio: 4 / 3,
                        child:
                            _NetworkPhoto(uri: item.url!, fit: BoxFit.cover)),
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

class _NetworkPhoto extends StatelessWidget {
  const _NetworkPhoto({required this.uri, this.fit = BoxFit.contain});

  final Uri uri;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image.network(
        uri.toString(),
        fit: fit,
        errorBuilder: (_, __, ___) =>
            const Center(child: Text(AppStrings.mediaUnavailable)),
      );
}

class _AddAlbumPhoto extends StatefulWidget {
  const _AddAlbumPhoto({required this.tools, required this.albumId});

  final MemberToolsController tools;
  final int albumId;

  @override
  State<_AddAlbumPhoto> createState() => _AddAlbumPhotoState();
}

class _AddAlbumPhotoState extends State<_AddAlbumPhoto> {
  static const _maxBytes = 20 * 1024 * 1024;
  final _caption = TextEditingController();
  XFile? _file;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await ImagePicker()
          .pickImage(source: ImageSource.gallery, requestFullMetadata: false);
      if (file != null && mounted) setState(() => _file = file);
    } catch (error) {
      if (mounted) setState(() => _error = displayError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final file = _file;
    if (file == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final size = await file.length();
      if (size < 1 || size > _maxBytes) {
        if (mounted) setState(() => _error = AppStrings.mediaInvalidPhoto);
        return;
      }
      final bytes = await file.readAsBytes();
      await widget.tools
          .uploadPhoto(widget.albumId, (bytes: bytes, caption: _caption.text));
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = displayError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: Scaffold(
          appBar: AppBar(title: const Text(AppStrings.mediaAddPhoto)),
          body: SafeArea(
              child: ListView(
            padding: const EdgeInsets.all(AppSizes.page),
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : _pick,
                icon: const Icon(AppAssets.photoIcon),
                label: const Text(AppStrings.mediaChoosePhoto),
              ),
              if (_file case final XFile file) ListTile(title: Text(file.name)),
              const SizedBox(height: AppSizes.gap),
              TextField(
                controller: _caption,
                enabled: !_busy,
                maxLength: 255,
                decoration:
                    const InputDecoration(labelText: AppStrings.mediaCaption),
              ),
              if (_error case final String error)
                Text(error,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              FilledButton(
                onPressed: _busy || _file == null ? null : _save,
                child: const Text(AppStrings.mediaAddPhoto),
              ),
              if (_busy) const LinearProgressIndicator(),
            ],
          )),
        ),
      );
}

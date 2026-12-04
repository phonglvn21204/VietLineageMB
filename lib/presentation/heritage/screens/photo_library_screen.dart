import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_routes.dart';
import '../../../shared_ui/widgets/workspace_heading.dart';

import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

typedef SamplePhoto = ({String title, String asset});

const samplePhotos = [
  (title: AppStrings.familyMemory, asset: AppAssets.familyMemoryPhoto),
  (title: AppStrings.clanTemple, asset: AppAssets.templePhoto),
  (title: AppStrings.ancestralHome, asset: AppAssets.housePhoto),
];

class PhotoLibraryScreen extends StatefulWidget {
  const PhotoLibraryScreen({super.key, this.clanId});

  final int? clanId;

  @override
  State<PhotoLibraryScreen> createState() => _PhotoLibraryScreenState();
}

class _PhotoLibraryScreenState extends State<PhotoLibraryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    const albums = [
      (title: AppStrings.familyAlbum, photos: [0]),
      (title: AppStrings.heritageAlbum, photos: [1, 2]),
    ];
    final filtered = albums
        .where((album) => album.title.toLowerCase().contains(_query))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.photoLibrary)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSizes.page),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            const WorkspaceHeading(
              title: AppStrings.photoLibrary,
              description: AppStrings.libraryPreview,
              icon: AppAssets.libraryIcon,
            ),
            if (widget.clanId case final int clanId) ...[
              const SizedBox(height: AppSizes.gap),
              OutlinedButton.icon(
                onPressed: () =>
                    context.push<void>(AppRoutes.restoration(clanId)),
                icon: const Icon(AppAssets.restorePhotoIcon),
                label: const Text(AppStrings.restorePhoto),
              ),
            ],
            const SizedBox(height: AppSizes.medium),
            TextField(
              onChanged: (text) =>
                  setState(() => _query = text.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: AppStrings.albumSearch,
                prefixIcon: Icon(AppAssets.searchIcon),
              ),
            ),
            const SizedBox(height: AppSizes.gap),
            Text(AppStrings.albumCount(filtered.length)),
            if (filtered.isEmpty)
              const ListTile(title: Text(AppStrings.noMatchingAlbums)),
            for (final album in filtered) ...[
              const SizedBox(height: AppSizes.small),
              _AlbumCard(title: album.title, photos: album.photos),
            ],
          ],
        ),
      ),
    );
  }
}

class _AlbumCard extends StatelessWidget {
  const _AlbumCard({required this.title, required this.photos});

  final String title;
  final List<int> photos;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(
            builder: (_) => _AlbumScreen(title: title, photos: photos),
          )),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 2,
                child: Image.asset(samplePhotos[photos.first].asset,
                    fit: BoxFit.cover, excludeFromSemantics: true),
              ),
              ListTile(
                title: Text(title),
                subtitle: Text(AppStrings.photoCount(photos.length)),
                trailing: const Icon(AppAssets.nextIcon),
              ),
            ],
          ),
        ),
      );
}

class _AlbumScreen extends StatelessWidget {
  const _AlbumScreen({required this.title, required this.photos});

  final String title;
  final List<int> photos;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: ListView.separated(
            padding: const EdgeInsets.all(AppSizes.page),
            itemCount: photos.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: AppSizes.medium),
            itemBuilder: (context, index) {
              final photo = samplePhotos[photos[index]];
              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () =>
                      Navigator.of(context).push<void>(MaterialPageRoute(
                    builder: (_) => _FullPhotoScreen(photo: photo),
                  )),
                  child: Column(
                    children: [
                      AspectRatio(
                        aspectRatio: 4 / 3,
                        child: Image.asset(photo.asset,
                            fit: BoxFit.cover, excludeFromSemantics: true),
                      ),
                      ListTile(
                          title: Text(photo.title),
                          trailing: const Icon(AppAssets.nextIcon)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
}

class _FullPhotoScreen extends StatelessWidget {
  const _FullPhotoScreen({required this.photo});

  final SamplePhoto photo;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(photo.title)),
        body: SafeArea(
          child: InteractiveViewer(
            child: Center(
              child: Image.asset(photo.asset, semanticLabel: photo.title),
            ),
          ),
        ),
      );
}

import 'package:flutter/material.dart';

import '../../../domain/repositories/member_tools_repository.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_strings.dart';

class AlbumGalleryScreen extends StatefulWidget {
  const AlbumGalleryScreen({
    super.key,
    required this.photos,
    required this.initialIndex,
  });

  final List<ClanMedia> photos;
  final int initialIndex;

  @override
  State<AlbumGalleryScreen> createState() => _AlbumGalleryScreenState();
}

class _AlbumGalleryScreenState extends State<AlbumGalleryScreen> {
  late int _index = widget.initialIndex;
  late final _pages = PageController(initialPage: _index);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    return Scaffold(
      appBar: AppBar(
        title: Text(photos[_index].caption ?? AppStrings.photoLibrary,
            overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: photos.length,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (context, index) {
                  final photo = photos[index];
                  return InteractiveViewer(
                    child: Center(
                      child: Image.network(
                        photo.url.toString(),
                        fit: BoxFit.contain,
                        semanticLabel:
                            photo.caption ?? AppStrings.originalPhoto,
                        errorBuilder: (_, __, ___) =>
                            const Text(AppStrings.mediaUnavailable),
                      ),
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: AppStrings.galleryPrevious,
                  onPressed:
                      _index > 0 ? () => _pages.jumpToPage(_index - 1) : null,
                  icon: const Icon(AppAssets.backIcon),
                ),
                Text(AppStrings.galleryPosition(_index + 1, photos.length)),
                IconButton(
                  tooltip: AppStrings.galleryNext,
                  onPressed: _index + 1 < photos.length
                      ? () => _pages.jumpToPage(_index + 1)
                      : null,
                  icon: const Icon(AppAssets.nextIcon),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

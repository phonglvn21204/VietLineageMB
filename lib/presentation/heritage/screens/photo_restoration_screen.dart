import 'package:flutter/material.dart';

import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/heritage_banner.dart';
import '../../../shared_ui/widgets/workspace_heading.dart';
import 'photo_library_screen.dart';

class PhotoRestorationScreen extends StatefulWidget {
  const PhotoRestorationScreen({super.key});

  @override
  State<PhotoRestorationScreen> createState() => _PhotoRestorationScreenState();
}

class _PhotoRestorationScreenState extends State<PhotoRestorationScreen> {
  SamplePhoto? _photo;
  bool _consent = false;
  final _goals = <String>{AppStrings.restoreClarity};

  Future<void> _choosePhoto() async {
    final selected = await showModalBottomSheet<SamplePhoto>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(AppSizes.medium),
          children: [
            ListTile(
                title: Text(AppStrings.chooseSamplePhoto,
                    style: Theme.of(context).textTheme.titleLarge)),
            for (final photo in samplePhotos)
              ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSizes.small),
                  child: Image.asset(photo.asset,
                      fit: BoxFit.cover,
                      width: AppSizes.buttonHeight,
                      height: AppSizes.buttonHeight,
                      excludeFromSemantics: true),
                ),
                title: Text(photo.title),
                onTap: () => Navigator.of(context).pop(photo),
              ),
          ],
        ),
      ),
    );
    if (mounted && selected != null) {
      setState(() {
        _photo = selected;
        _consent = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.restorePhoto)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSizes.page),
          children: [
            const WorkspaceHeading(
              title: AppStrings.restorePhoto,
              description: AppStrings.restorePhotoSubtitle,
              icon: AppAssets.restorePhotoIcon,
            ),
            const SizedBox(height: AppSizes.gap),
            const HeritageBanner(
              asset: AppAssets.ceremonyPhoto03,
              sourceAspectRatio: AppSizes.ceremonyPhotoRatio,
            ),
            const SizedBox(height: AppSizes.small),
            const Text(AppStrings.restorationIllustration),
            const SizedBox(height: AppSizes.medium),
            Wrap(
              spacing: AppSizes.small,
              runSpacing: AppSizes.small,
              children: [
                for (final (index, label) in [
                  AppStrings.restStepPhoto,
                  AppStrings.restStepMethod,
                  AppStrings.restStepConfirm,
                  AppStrings.restStepCompare,
                ].indexed)
                  Chip(
                    label: Text(label),
                    backgroundColor: index ==
                            (photo == null
                                ? 0
                                : _consent
                                    ? 2
                                    : 1)
                        ? Theme.of(context).colorScheme.secondaryContainer
                        : null,
                  ),
              ],
            ),
            const SizedBox(height: AppSizes.medium),
            Text(AppStrings.originalPhoto,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSizes.small),
            Card(
              clipBehavior: Clip.antiAlias,
              child: photo == null
                  ? const Padding(
                      padding: EdgeInsets.all(AppSizes.large),
                      child: Column(
                        children: [
                          Icon(AppAssets.photoIcon),
                          SizedBox(height: AppSizes.small),
                          Text(AppStrings.choosePhotoFirst),
                        ],
                      ),
                    )
                  : AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Image.asset(photo.asset,
                          fit: BoxFit.contain, semanticLabel: photo.title),
                    ),
            ),
            const SizedBox(height: AppSizes.small),
            OutlinedButton.icon(
              onPressed: _choosePhoto,
              icon: const Icon(AppAssets.libraryIcon),
              label: Text(photo == null
                  ? AppStrings.chooseSamplePhoto
                  : AppStrings.changeSamplePhoto),
            ),
            const SizedBox(height: AppSizes.large),
            Text(AppStrings.restorationGoal,
                style: Theme.of(context).textTheme.titleMedium),
            for (final goal in [
              AppStrings.restoreClarity,
              AppStrings.restoreDamage,
              AppStrings.restoreColor,
            ])
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(goal),
                value: _goals.contains(goal),
                onChanged: (checked) => setState(() {
                  if (checked == true) {
                    _goals.add(goal);
                  } else {
                    _goals.remove(goal);
                  }
                }),
              ),
            const SizedBox(height: AppSizes.medium),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(AppStrings.restoreConsent),
              value: _consent,
              onChanged: photo == null
                  ? null
                  : (value) => setState(() => _consent = value ?? false),
            ),
            const Text(AppStrings.restorationUnavailable),
            const SizedBox(height: AppSizes.small),
            const FilledButton(
              onPressed: null,
              child: Text(AppStrings.startRestoration),
            ),
          ],
        ),
      ),
    );
  }
}

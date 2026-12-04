import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';

/// Bundled illustration only; never used as a fallback for server media.
class HeritageBanner extends StatelessWidget {
  const HeritageBanner({
    super.key,
    required this.asset,
    required this.sourceAspectRatio,
    this.aspectRatio = AppSizes.heritageBannerRatio,
  });

  final String asset;
  final double sourceAspectRatio;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.radius),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final pixelRatio = MediaQuery.devicePixelRatioOf(context);
              final decodeWidth = math.max(
                constraints.maxWidth,
                constraints.maxHeight * sourceAspectRatio,
              );
              return Image.asset(
                asset,
                fit: BoxFit.cover,
                cacheWidth: math.max(1, (decodeWidth * pixelRatio).ceil()),
                excludeFromSemantics: true,
              );
            },
          ),
        ),
      );
}

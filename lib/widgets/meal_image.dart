import 'dart:math';

import 'package:flutter/material.dart';

import '../data/dummy_recipes.dart';

/// A recipe's picture. This front-end-only version has no internet: each
/// sample recipe has a photo stored in the app at
/// `assets/images/recipes/<id>.jpg` (credits in PHOTO_CREDITS.md). If a photo
/// is missing, the recipe's icon on a colored background is shown instead.
class MealImage extends StatelessWidget {
  const MealImage(this.url, {super.key, this.width, this.height});

  /// `local:` followed by the recipe id, for the sample recipes.
  final String url;
  final double? width;
  final double? height;

  /// The photo asset for a `local:<id>` picture.
  static String? assetFor(String url) => url.startsWith('local:')
      ? 'assets/images/recipes/${url.substring('local:'.length)}.jpg'
      : null;

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(url);
    if (asset == null) return _iconPicture(context);
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: BoxFit.cover,
      // decode small pictures at about the size they are shown
      cacheWidth: width == null
          ? null
          : (width! * MediaQuery.devicePixelRatioOf(context)).round(),
      errorBuilder: (context, _, _) => _iconPicture(context),
    );
  }

  Widget _iconPicture(BuildContext context) {
    final recipe = url.startsWith('local:')
        ? dummyRecipeById(url.substring('local:'.length))
        : null;
    final base = recipe?.color ??
        Theme.of(context).colorScheme.surfaceContainerHighest;
    final dark = Color.lerp(base, Colors.black, 0.35)!;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, dark],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final side = min(
            box.maxWidth.isFinite ? box.maxWidth : 120.0,
            box.maxHeight.isFinite ? box.maxHeight : 120.0,
          );
          return Center(
            child: Icon(
              recipe?.icon ?? Icons.restaurant,
              size: (side * 0.45).clamp(20.0, 96.0),
              color: Colors.white.withValues(alpha: 0.9),
            ),
          );
        },
      ),
    );
  }
}

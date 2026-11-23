import 'dart:math';

import 'package:flutter/material.dart';

import '../data/dummy_recipes.dart';

/// A recipe's picture. This front-end-only version has no photos from the
/// internet: each sample recipe has its own icon on a colored background.
class MealImage extends StatelessWidget {
  const MealImage(this.url, {super.key, this.width, this.height});

  /// `local:` followed by the recipe id, for the sample recipes.
  final String url;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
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

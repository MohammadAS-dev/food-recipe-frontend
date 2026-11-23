import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/meal.dart';
import '../services/recipe_names.dart';

/// A recipe's name on a card. In Arabic, shows the translated name with the
/// English name in small text under it (English only until it's ready).
class MealTitle extends StatelessWidget {
  const MealTitle(this.meal, {super.key, this.style, this.maxLines = 2});

  final MealSummary meal;
  final TextStyle? style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final english =
        Text(meal.name, style: style, maxLines: maxLines, overflow: TextOverflow.ellipsis);
    if (!S.of(context).isArabic) return english;

    final names = RecipeNameTranslations.instance..want(meal);
    return ListenableBuilder(
      listenable: names,
      builder: (context, _) {
        final arabic = names.arabic(meal.id);
        if (arabic == null) return english;
        final theme = Theme.of(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(rtl(arabic),
                style: style, maxLines: maxLines, overflow: TextOverflow.ellipsis),
            Text(
              meal.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        );
      },
    );
  }
}

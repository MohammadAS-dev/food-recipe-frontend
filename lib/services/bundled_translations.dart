import '../data/dummy_recipes.dart';

/// The Arabic text of the sample recipes (names and cooking steps), read
/// from lib/data/dummy_recipes.dart. Ingredient names come from
/// lib/l10n/arabic_names.dart and amounts are translated by
/// lib/l10n/arabic_measures.dart, so every recipe is fully Arabic offline.
class BundledTranslations {
  BundledTranslations({
    this.names = const {},
    this.ingredients = const {},
    this.measures = const {},
    this.steps = const {},
  });

  /// Recipe id -> Arabic name.
  final Map<String, String> names;

  /// English ingredient name (lower case) -> Arabic.
  final Map<String, String> ingredients;

  /// English amount text, or the words after an amount -> Arabic.
  final Map<String, String> measures;

  /// Recipe id -> Arabic cooking steps (same order as the English steps).
  final Map<String, List<String>> steps;

  factory BundledTranslations.fromRecipes(List<DummyRecipe> recipes) =>
      BundledTranslations(
        names: {for (final r in recipes) r.id: r.nameAr},
        steps: {for (final r in recipes) r.id: r.stepsAr},
      );

  static BundledTranslations _current =
      BundledTranslations.fromRecipes(dummyRecipes);

  /// The translations in use.
  static BundledTranslations get current => _current;

  /// Kept so code shared with the online version can wait for it; the
  /// sample translations are always ready.
  static Future<void> load() => Future.value();

  /// For tests: use these translations instead.
  static void debugUse(BundledTranslations t) => _current = t;

  String? ingredient(String english) => ingredients[english.trim().toLowerCase()];
}

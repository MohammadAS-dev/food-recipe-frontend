import 'dart:math';

import '../data/dummy_recipes.dart';
import '../models/meal.dart';
import 'ingredient_search.dart';

class MealApiException implements Exception {
  final String message;

  /// True when the server could not be reached (kept for the screens; the
  /// local data never fails).
  final bool offline;
  MealApiException(this.message, {this.offline = false});

  @override
  String toString() => message;
}

/// The recipe "service" of this front-end-only version.
///
/// It has the same methods as the online version, but answers from the
/// sample recipes in lib/data/dummy_recipes.dart. No internet requests are
/// made. A short [delay] makes loading look like a real app.
class MealApi {
  MealApi({this.delay = const Duration(milliseconds: 250), Random? random})
      : _random = random ?? Random();

  final Duration delay;
  final Random _random;

  Future<T> _answer<T>(T Function() value) async {
    if (delay > Duration.zero) await Future.delayed(delay);
    return value();
  }

  /// All ingredient names used by the recipes, for autocomplete.
  Future<List<String>> listIngredients() => _answer(() => {
        for (final r in dummyRecipes)
          for (final (name, _) in r.ingredients) name,
      }.toList()
        ..sort());

  /// Recipe category names (Beef, Chicken, Dessert…).
  Future<List<String>> listCategories() => _answer(
      () => {for (final r in dummyRecipes) r.category}.toList()..sort());

  /// All recipes in one category.
  Future<List<MealSummary>> filterByCategory(String category) => _answer(() => [
        for (final r in dummyRecipes)
          if (r.category == category) r.summary,
      ]);

  /// Recipes that use a single ingredient ("Tomatoes" also finds "Tomato").
  Future<List<MealSummary>> filterByIngredient(String ingredient) {
    final key = ingredientKey(ingredient);
    return _answer(() => [
          for (final r in dummyRecipes)
            if (r.ingredients.any((i) => ingredientKey(i.$1) == key)) r.summary,
        ]);
  }

  /// Searches each ingredient, then ranks recipes by how many of the
  /// ingredients they use (most matches first).
  ///
  /// [variants] lists other spellings to search for an ingredient (for
  /// "Tomato": Tomato and Tomatoes); a recipe using any of them counts once.
  Future<List<RankedMeal>> findByIngredients(
    List<String> ingredients, {
    Map<String, List<String>> variants = const {},
  }) async {
    final results = await Future.wait(ingredients.map((i) async {
      final names = variants[i] ?? [i];
      final lists = await Future.wait(names.map(filterByIngredient));
      final unique = {
        for (final list in lists)
          for (final meal in list) meal.id: meal,
      };
      return MapEntry(i, unique.values.toList());
    }));

    final byId = <String, MealSummary>{};
    final matches = <String, List<String>>{};
    for (final entry in results) {
      for (final meal in entry.value) {
        byId[meal.id] = meal;
        matches.putIfAbsent(meal.id, () => []).add(entry.key);
      }
    }

    final ranked = byId.values
        .map((m) => RankedMeal(meal: m, matched: matches[m.id]!))
        .toList()
      ..sort((a, b) {
        final byCount = b.matched.length.compareTo(a.matched.length);
        return byCount != 0 ? byCount : a.meal.name.compareTo(b.meal.name);
      });
    return ranked;
  }

  /// Full recipe details by id.
  Future<Meal?> lookup(String id) =>
      _answer(() => dummyRecipeById(id)?.toMeal());

  /// A random recipe, for the "Surprise me" button.
  Future<Meal?> random() => _answer(
      () => dummyRecipes[_random.nextInt(dummyRecipes.length)].toMeal());
}

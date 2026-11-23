import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/arabic_measures.dart';
import '../l10n/arabic_names.dart';
import '../models/meal.dart';
import 'bundled_translations.dart';
import 'recipe_names.dart';
import 'translator.dart';

/// A recipe's text in Arabic. Lists are in the same order as the recipe's
/// ingredients and steps.
class TranslatedRecipe {
  const TranslatedRecipe({
    required this.name,
    required this.ingredients,
    required this.measures,
    required this.steps,
  });

  final String name;
  final List<String> ingredients;
  final List<String> measures;
  final List<String> steps;

  Map<String, dynamic> toJson() => {
        'name': name,
        'ingredients': ingredients,
        'measures': measures,
        'steps': steps,
      };

  factory TranslatedRecipe.fromJson(Map<String, dynamic> j) => TranslatedRecipe(
        name: j['name'] as String,
        ingredients: List<String>.from(j['ingredients'] as List),
        measures: List<String>.from(j['measures'] as List),
        steps: List<String>.from(j['steps'] as List),
      );
}

/// Splits a recipe's instructions into steps (one per paragraph).
List<String> recipeSteps(Meal meal) => meal.instructions
    .split(RegExp(r'\r?\n'))
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toList();

/// Translates recipes to Arabic and keeps each translation on the phone, so
/// a recipe is only translated once (this saves the free daily limit).
class RecipeTranslationService {
  RecipeTranslationService({Translator? translator})
      : _translator = translator ?? const OfflineTranslator();

  static final instance = RecipeTranslationService();

  final Translator _translator;
  final _memory = <String, TranslatedRecipe>{};

  Future<TranslatedRecipe> toArabic(Meal meal) async {
    // The version number makes translations saved before the amount fixes
    // be done again.
    final key = 'tr_ar_v5_${meal.id}';
    final cached = _memory[key] ?? await _readSaved(key);
    if (cached != null) return _memory[key] = cached;

    final steps = recipeSteps(meal);

    // First choice: the translations shipped with the app (every recipe in
    // TheMealDB, translated once). Only what is missing there, e.g. a
    // recipe added later, goes to the online translation service.
    await BundledTranslations.load();
    final bundle = BundledTranslations.current;
    final bundledName = bundle.names[meal.id];
    final bundledSteps = bundle.steps[meal.id];
    final useBundledSteps =
        bundledSteps != null && bundledSteps.length == steps.length;

    // Ingredient names: our own Arabic list first, then the shipped file.
    final known = [for (final l in meal.ingredients) arabicIngredientName(l.name)];

    final toTranslate = <String>[];
    int add(String text) {
      if (text.trim().isEmpty) return -1;
      toTranslate.add(text);
      return toTranslate.length - 1;
    }

    final nameIdx = bundledName == null ? add(meal.name) : -1;
    final ingIdx = [
      for (var i = 0; i < meal.ingredients.length; i++)
        known[i] == null ? add(meal.ingredients[i].name) : -1,
    ];
    // Amounts like "1 1/2 tsp" are translated here ("ملعقة ونصف وسط");
    // extra words ("chopped") come from the shipped file or go online.
    final localMeasures = [
      for (final l in meal.ingredients) translateMeasure(l.measure),
    ];
    final bundledMeasures = [
      for (var i = 0; i < meal.ingredients.length; i++)
        bundle.measures[localMeasures[i] == null
            ? meal.ingredients[i].measure.trim()
            : localMeasures[i]!.rest],
    ];
    final measureIdx = [
      for (var i = 0; i < meal.ingredients.length; i++)
        bundledMeasures[i] != null
            ? -1
            : add(localMeasures[i] == null
                ? meal.ingredients[i].measure
                : localMeasures[i]!.rest),
    ];
    final stepIdx = [for (final s in steps) useBundledSteps ? -1 : add(s)];

    final out = toTranslate.isEmpty
        ? const <String>[]
        : await _translator.translate(toTranslate);
    String pick(int i, String fallback) => i < 0 ? fallback : out[i];

    String measure(int i) {
      final extra = bundledMeasures[i] ??
          (measureIdx[i] >= 0 ? out[measureIdx[i]] : null);
      final local = localMeasures[i];
      if (local == null) return extra ?? meal.ingredients[i].measure;
      return [local.arabic, if (local.rest.isNotEmpty && extra != null) extra]
          .join(' ');
    }

    final result = TranslatedRecipe(
      name: bundledName ?? pick(nameIdx, meal.name),
      ingredients: [
        for (var i = 0; i < meal.ingredients.length; i++)
          known[i] ?? pick(ingIdx[i], meal.ingredients[i].name),
      ],
      measures: [for (var i = 0; i < meal.ingredients.length; i++) measure(i)],
      steps: useBundledSteps
          ? bundledSteps
          : [for (var i = 0; i < steps.length; i++) pick(stepIdx[i], steps[i])],
    );

    _memory[key] = result;
    // Cards elsewhere can now show this recipe's Arabic name too.
    RecipeNameTranslations.instance.remember(meal.id, result.name);
    // Only online translations need saving; the shipped file is always there.
    if (toTranslate.isNotEmpty) await _save(key, result);
    return result;
  }

  Future<TranslatedRecipe?> _readSaved(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      return raw == null
          ? null
          : TranslatedRecipe.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> _save(String key, TranslatedRecipe r) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(r.toJson()));
    } catch (_) {
      // Not saved; it will simply be translated again next time.
    }
  }
}

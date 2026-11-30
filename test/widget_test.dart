import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recipe_finder/data/dummy_recipes.dart';
import 'package:recipe_finder/l10n/arabic_measures.dart';
import 'package:recipe_finder/l10n/arabic_names.dart';
import 'package:recipe_finder/main.dart';
import 'package:recipe_finder/screens/meal_detail_screen.dart';
import 'package:recipe_finder/services/app_settings.dart';
import 'package:recipe_finder/services/ingredient_search.dart';
import 'package:recipe_finder/services/meal_api.dart';
import 'package:recipe_finder/services/recipe_translation.dart';
import 'package:recipe_finder/widgets/meal_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The local recipe "service" without the loading delay.
MealApi testApi() => MealApi(delay: Duration.zero);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('sample recipes', () {
    test('there are 20-30 recipes with unique ids and names', () {
      expect(dummyRecipes.length, inInclusiveRange(20, 30));
      expect(dummyRecipes.map((r) => r.id).toSet().length, dummyRecipes.length);
      expect(dummyRecipes.map((r) => r.name).toSet().length, dummyRecipes.length);
    });

    test('every recipe is complete in English and Arabic', () {
      for (final r in dummyRecipes) {
        expect(r.nameAr, isNotEmpty, reason: r.name);
        expect(r.ingredients, isNotEmpty, reason: r.name);
        expect(r.steps, isNotEmpty, reason: r.name);
        expect(r.stepsAr.length, r.steps.length,
            reason: '${r.name}: one Arabic step per English step');
        expect(recipeSteps(r.toMeal()), r.steps, reason: r.name);
      }
    });

    test('every recipe has a photo in the app', () {
      for (final r in dummyRecipes) {
        final asset = MealImage.assetFor(r.summary.thumbnail)!;
        expect(File(asset).existsSync(), isTrue, reason: '${r.name}: $asset');
      }
    });

    test('every ingredient has an Arabic name and every amount translates', () {
      for (final r in dummyRecipes) {
        for (final (name, measure) in r.ingredients) {
          expect(arabicIngredientName(name), isNotNull,
              reason: '${r.name}: no Arabic name for "$name"');
          final m = translateMeasure(measure);
          expect(m, isNotNull, reason: '${r.name}: amount "$measure"');
          expect(m!.rest, isEmpty, reason: '${r.name}: amount "$measure"');
        }
      }
    });
  });

  group('local recipe service', () {
    test('lists ingredients and categories from the sample recipes', () async {
      final api = testApi();
      expect(await api.listIngredients(), containsAll(['Chickpeas', 'Tahini']));
      expect(await api.listCategories(),
          containsAll(['Chicken', 'Dessert', 'Breakfast']));
    });

    test('ranks recipes by how many ingredients they use', () async {
      final results = await testApi().findByIngredients(['Chickpeas', 'Tahini']);
      expect(results.first.meal.name, 'Hummus');
      expect(results.first.matched, ['Chickpeas', 'Tahini']);
      expect(results.map((r) => r.meal.name), contains('Falafel'));
    });

    test('a singular name also finds plural ingredients', () async {
      final results = await testApi().findByIngredients(['Potato']);
      expect(results.map((r) => r.meal.name), contains('Chicken and Potato Bake'));
    });

    test('lookup and random return full recipes', () async {
      final api = testApi();
      final hummus = await api.lookup('1001');
      expect(hummus!.name, 'Hummus');
      expect(hummus.ingredients.first.name, 'Chickpeas');
      expect(await api.random(), isNotNull);
      expect(await api.lookup('nope'), isNull);
    });
  });

  test('recipes are fully Arabic without any translation service', () async {
    final tr = await RecipeTranslationService().toArabic(dummyRecipes.first.toMeal());
    expect(tr.name, 'حمص بالطحينة');
    expect(tr.ingredients.first, 'حمص');
    expect(tr.measures.first, 'كوبان');
    expect(tr.steps, dummyRecipes.first.stepsAr);
  });

  test('Arabic typing finds sample ingredients', () {
    final all = [for (final r in dummyRecipes) for (final (n, _) in r.ingredients) n];
    expect(suggestIngredients(all, 'طحين', localNames: arabicIngredientLookup),
        contains('Tahini'));
  });

  testWidgets('search by ingredients and open a recipe', (tester) async {
    await tester.pumpWidget(RecipeFinderApp(api: testApi()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'tahini');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Tahini'), findsOneWidget);

    await tester.tap(find.text('Find recipes (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Hummus'), findsOneWidget);
    expect(find.text('Uses 1 of 1: Tahini'), findsOneWidget);

    await tester.tap(find.text('Hummus'));
    await tester.pumpAndSettle();
    expect(find.text('Ingredients'), findsOneWidget);
    expect(find.text('Chickpeas'), findsOneWidget);
  });

  testWidgets('recipe menu shows categories and recipes', (tester) async {
    await tester.pumpWidget(RecipeFinderApp(api: testApi()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recipes'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ChoiceChip, 'Chicken'), findsOneWidget);
    expect(find.text('Chicken Shawarma'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Dessert'));
    await tester.pumpAndSettle();
    expect(find.text('Knafeh'), findsOneWidget);
  });

  testWidgets('recipe page in Arabic is right-to-left and fully translated',
      (tester) async {
    final hummus = dummyRecipes.first;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: MealDetailScreen(
        api: testApi(),
        summary: hummus.summary,
        preloaded: hummus.toMeal(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('حمص بالطحينة'), findsOneWidget);
    expect(find.textContaining('طحينة'), findsWidgets);
    expect(find.text(hummus.stepsAr.first), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(CustomScrollView))),
        TextDirection.rtl);
  });

  testWidgets('Arabic setting keeps pages left-to-right', (tester) async {
    await tester.pumpWidget(RecipeFinderApp(
        api: testApi(), settings: AppSettings(languageCode: 'ar')));
    await tester.pumpAndSettle();
    expect(find.textContaining('الرئيسية'), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(NavigationBar))),
        TextDirection.ltr);
  });
}

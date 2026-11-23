# Recipe Finder – Part 1 (front end only)

A Flutter app that finds recipes from the ingredients you already have.

This is the **front-end-only version**: it makes **no internet requests**.
All recipes come from 26 sample recipes stored in the app, in English and
Arabic, so it works fully offline.

## What it does

1. **Home**: add the ingredients you have (typing with autocomplete, in English or
   Arabic, or quick-add chips), then **Find recipes** or **Surprise me**.
2. **Results**: recipes ranked by how many of your ingredients they use.
3. **Recipe page**: ingredients (the ones you have are ticked), amounts and
   cooking steps, and a heart to save it.
4. **Recipes menu**: browse by category, **Shuffle**, or **Pick one for me**.
5. **Favorites**: saved on the phone.
6. **Settings**: English / العربية, and Light / Dark / System theme.

## Sample data

`lib/data/dummy_recipes.dart` holds 26 recipes (Lebanese favourites like
hummus, tabbouleh, manakish and knafeh, plus pasta, pizza, curry, burgers,
pancakes and more). Each has:

- an English and Arabic name
- ingredients with amounts ("1 1/2 tsp" shows as "ملعقة ونصف وسط")
- cooking steps in English and Arabic
- a category, a cuisine, and an icon with a color used as its picture

To add a recipe, add another `DummyRecipe(...)` to that list. Arabic names for
new ingredients go in `lib/l10n/arabic_names.dart`.

## Project structure

```
lib/
  main.dart                     app start, theme, language
  data/dummy_recipes.dart       the 26 sample recipes (English + Arabic)
  models/meal.dart              data classes
  services/meal_api.dart        answers from the sample recipes (no internet)
  services/ingredient_search.dart  autocomplete and Tomato/Tomatoes matching
  services/favorites_store.dart    favorites saved on the phone
  services/app_settings.dart       language and theme, saved on the phone
  l10n/                         English/Arabic text, ingredient names, amounts
  screens/                      home, results, recipe, menu, favorites, settings
  widgets/                      recipe picture and title
test/widget_test.dart           tests for the data, search, Arabic and screens
```

## Run it

```bash
flutter pub get
flutter run
```

Run the tests with `flutter test`.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/strings.dart';
import 'screens/main_shell.dart';
import 'services/app_settings.dart';
import 'services/bundled_translations.dart';
import 'services/favorites_store.dart';
import 'services/meal_api.dart';
import 'services/recipe_names.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FavoritesStore.instance.load();
  await BundledTranslations.load();
  await RecipeNameTranslations.instance.loadSaved();
  final settings = await AppSettings.load();
  runApp(RecipeFinderApp(api: MealApi(), settings: settings));
}

class RecipeFinderApp extends StatelessWidget {
  RecipeFinderApp({super.key, required this.api, AppSettings? settings})
      : settings = settings ?? AppSettings();

  final MealApi api;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    const seed = Colors.deepOrange;
    // Rebuild the whole app when the language or theme changes.
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        onGenerateTitle: (context) => S.of(context).appTitle,
        debugShowCheckedModeBanner: false,
        themeMode: settings.themeMode,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: seed),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme:
              ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark),
          useMaterial3: true,
        ),
        locale: settings.locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // Pages keep the same left-to-right layout in both languages; only
        // the recipe details page switches to right-to-left in Arabic.
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.ltr, child: child!),
        home: MainShell(api: api, settings: settings),
      ),
    );
  }
}

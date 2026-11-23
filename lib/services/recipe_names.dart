import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal.dart';
import 'bundled_translations.dart';
import 'translator.dart';

/// Arabic names for recipes shown on cards (recipe menu, results,
/// favorites).
///
/// Cards ask for their name with [want]; names are collected for a moment
/// and translated together, so only recipes actually shown are translated.
/// Every name is saved on the phone and never translated twice.
class RecipeNameTranslations extends ChangeNotifier {
  RecipeNameTranslations({Translator? translator})
      : _translator = translator ?? const OfflineTranslator();

  /// The app-wide instance (tests may replace it).
  static RecipeNameTranslations instance = RecipeNameTranslations();

  static const _key = 'recipe_names_ar';

  final Translator _translator;
  final _names = <String, String>{};
  final _queue = <String, String>{}; // id -> English name
  final _failed = <String>{};
  Timer? _timer;
  bool _loaded = false;

  /// The Arabic name: from the translations shipped with the app, or one
  /// translated online.
  String? arabic(String id) =>
      BundledTranslations.current.names[id] ?? _names[id];

  /// Asks for [meal]'s Arabic name (translated shortly, then [notifyListeners]).
  /// Names in the shipped file need nothing.
  void want(MealSummary meal) {
    if (BundledTranslations.current.names.containsKey(meal.id) ||
        _names.containsKey(meal.id) ||
        _queue.containsKey(meal.id) ||
        _failed.contains(meal.id)) {
      return;
    }
    _queue[meal.id] = meal.name;
    _timer ??= Timer(const Duration(milliseconds: 300), _flush);
  }

  /// Stores a name translated elsewhere (the recipe details page).
  void remember(String id, String arabicName) {
    if (_names[id] == arabicName) return;
    _names[id] = arabicName;
    notifyListeners();
    _save();
  }

  Future<void> _flush() async {
    _timer = null;
    await _load();
    final batch = Map.of(_queue)..removeWhere((id, _) => _names.containsKey(id));
    _queue.clear();
    if (batch.isEmpty) {
      notifyListeners();
      return;
    }
    try {
      final out = await _translator.translate(batch.values.toList());
      var i = 0;
      for (final id in batch.keys) {
        _names[id] = out[i++];
      }
      await _save();
    } catch (_) {
      // Daily limit or no internet: these cards keep their English names
      // until the app is opened again.
      _failed.addAll(batch.keys);
    }
    notifyListeners();
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final saved = Map<String, String>.from(jsonDecode(raw) as Map);
        saved.forEach((id, name) => _names.putIfAbsent(id, () => name));
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(_names));
    } catch (_) {}
  }

  /// Loads saved names at startup so cards show Arabic right away.
  Future<void> loadSaved() async {
    await _load();
    notifyListeners();
  }
}

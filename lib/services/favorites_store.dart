import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal.dart';

/// Keeps the user's favorite recipes on the phone.
class FavoritesStore extends ChangeNotifier {
  FavoritesStore._();
  static final instance = FavoritesStore._();

  static const _key = 'favorites';
  final Map<String, MealSummary> _items = {};

  List<MealSummary> get items => _items.values.toList().reversed.toList();
  bool contains(String id) => _items.containsKey(id);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final raw in prefs.getStringList(_key) ?? const <String>[]) {
        final meal = MealSummary.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        _items[meal.id] = meal;
      }
    } catch (_) {
      // If saved data is unreadable, start with an empty list.
    }
    notifyListeners();
  }

  Future<void> toggle(MealSummary meal) async {
    if (_items.remove(meal.id) == null) _items[meal.id] = meal;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      _items.values.map((m) => jsonEncode(m.toJson())).toList(),
    );
  }
}

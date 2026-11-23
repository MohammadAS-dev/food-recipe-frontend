import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's language and theme choices, saved on the phone.
class AppSettings extends ChangeNotifier {
  AppSettings({
    ThemeMode themeMode = ThemeMode.system,
    String languageCode = 'en',
  })  : _themeMode = themeMode,
        _languageCode = languageCode;

  static const _themeKey = 'theme_mode';
  static const _languageKey = 'language';
  static const supportedLanguages = ['en', 'ar'];

  ThemeMode _themeMode;
  String _languageCode;

  ThemeMode get themeMode => _themeMode;
  Locale get locale => Locale(_languageCode);

  static Future<AppSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final theme = ThemeMode.values.firstWhere(
        (m) => m.name == prefs.getString(_themeKey),
        orElse: () => ThemeMode.system,
      );
      final lang = prefs.getString(_languageKey);
      return AppSettings(
        themeMode: theme,
        languageCode: supportedLanguages.contains(lang) ? lang! : 'en',
      );
    } catch (_) {
      return AppSettings();
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _save(_themeKey, mode.name);
  }

  Future<void> setLanguage(String code) async {
    if (code == _languageCode || !supportedLanguages.contains(code)) return;
    _languageCode = code;
    notifyListeners();
    await _save(_languageKey, code);
  }

  Future<void> _save(String key, String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    } catch (_) {
      // The choice still applies now, it just won't be remembered.
    }
  }
}

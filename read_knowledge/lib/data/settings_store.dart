import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-Einstellungen: Sprache und Darstellung (hell, dunkel oder wie das System).
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._prefs) {
    final code = _prefs.getString(_languageKey);
    if (languageCodes.contains(code)) _locale = Locale(code!);
    _themeMode = switch (_prefs.getString(_themeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static const languageCodes = ['de', 'en', 'es'];
  static const _languageKey = 'language';
  static const _themeKey = 'theme';

  final SharedPreferences _prefs;
  Locale? _locale;
  ThemeMode _themeMode = ThemeMode.system;

  /// Gewählte Sprache; null bedeutet, dass die Systemsprache gilt.
  Locale? get locale => _locale;

  /// Gewählte Darstellung; [ThemeMode.system] folgt der Einstellung des Geräts.
  ThemeMode get themeMode => _themeMode;

  Future<void> setLanguage(String? code) async {
    _locale = code == null ? null : Locale(code);
    notifyListeners();
    if (code == null) {
      await _prefs.remove(_languageKey);
    } else {
      await _prefs.setString(_languageKey, code);
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    if (mode == ThemeMode.system) {
      await _prefs.remove(_themeKey);
    } else {
      await _prefs.setString(_themeKey, mode.name);
    }
  }
}

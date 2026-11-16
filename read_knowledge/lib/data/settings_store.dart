import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-Einstellungen. Bisher nur die Sprache der Oberfläche.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._prefs) {
    final code = _prefs.getString(_languageKey);
    if (languageCodes.contains(code)) _locale = Locale(code!);
  }

  static const languageCodes = ['de', 'en', 'es'];
  static const _languageKey = 'language';

  final SharedPreferences _prefs;
  Locale? _locale;

  /// Gewählte Sprache; null bedeutet, dass die Systemsprache gilt.
  Locale? get locale => _locale;

  Future<void> setLanguage(String? code) async {
    _locale = code == null ? null : Locale(code);
    notifyListeners();
    if (code == null) {
      await _prefs.remove(_languageKey);
    } else {
      await _prefs.setString(_languageKey, code);
    }
  }
}

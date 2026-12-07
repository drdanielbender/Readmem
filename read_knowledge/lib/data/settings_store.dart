import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'library_store.dart';

/// App-Einstellungen: Sprache, Darstellung (hell, dunkel oder wie das System)
/// und die Reihenfolge der Bibliothek.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._prefs) {
    final code = _prefs.getString(_languageKey);
    if (languageCodes.contains(code)) _locale = Locale(code!);
    _themeMode = switch (_prefs.getString(_themeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _librarySort = LibrarySort.values.asNameMap()[_prefs.getString(_sortKey)] ?? LibrarySort.recent;
    _shareIncludeNote = _prefs.getBool(_shareNoteKey) ?? true;
  }

  static const languageCodes = ['de', 'en', 'es'];
  static const _languageKey = 'language';
  static const _themeKey = 'theme';
  static const _sortKey = 'librarySort';
  static const _shareNoteKey = 'shareIncludeNote';

  final SharedPreferences _prefs;
  Locale? _locale;
  ThemeMode _themeMode = ThemeMode.system;
  LibrarySort _librarySort = LibrarySort.recent;
  bool _shareIncludeNote = true;

  /// Gewählte Sprache; null bedeutet, dass die Systemsprache gilt.
  Locale? get locale => _locale;

  /// Gewählte Darstellung; [ThemeMode.system] folgt der Einstellung des Geräts.
  ThemeMode get themeMode => _themeMode;

  /// Reihenfolge der Bücher in der Bibliothek.
  LibrarySort get librarySort => _librarySort;

  /// Ob beim Teilen eines Highlights die eigene Notiz mitgeht. Die letzte Wahl
  /// gilt beim nächsten Teilen wieder.
  bool get shareIncludeNote => _shareIncludeNote;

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

  Future<void> setLibrarySort(LibrarySort sort) async {
    _librarySort = sort;
    notifyListeners();
    if (sort == LibrarySort.recent) {
      await _prefs.remove(_sortKey);
    } else {
      await _prefs.setString(_sortKey, sort.name);
    }
  }

  Future<void> setShareIncludeNote(bool value) async {
    _shareIncludeNote = value;
    notifyListeners();
    await _prefs.setBool(_shareNoteKey, value);
  }

  /// Einstellungen, die in eine Sicherung gehören.
  Map<String, Object?> toBackup() => {
        'language': _locale?.languageCode,
        'theme': _themeMode.name,
        'librarySort': _librarySort.name,
        'shareIncludeNote': _shareIncludeNote,
      };

  /// Übernimmt Einstellungen aus einer Sicherung. Fehlende oder unbekannte
  /// Werte lassen die jeweilige Einstellung, wie sie ist.
  Future<void> restoreBackup(Map<String, Object?> values) async {
    if (values.containsKey('language')) {
      final code = values['language'];
      if (code == null) {
        await setLanguage(null);
      } else if (languageCodes.contains(code)) {
        await setLanguage(code as String);
      }
    }
    final theme = ThemeMode.values.asNameMap()[values['theme']];
    if (theme != null) await setThemeMode(theme);
    final sort = LibrarySort.values.asNameMap()[values['librarySort']];
    if (sort != null) await setLibrarySort(sort);
    final includeNote = values['shareIncludeNote'];
    if (includeNote is bool) await setShareIncludeNote(includeNote);
  }
}

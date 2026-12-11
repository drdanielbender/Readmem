import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/library_store.dart';
import '../data/models.dart';
import 'obsidian_format.dart';
import 'vault_folder.dart';

/// Antwort, wenn der gewählte Ordner kein Obsidian-Vault ist.
enum NotVaultChoice { useAnyway, pickAgain, cancel }

/// Ergebnis eines Exports.
class ObsidianExportResult {
  const ObsidianExportResult({
    required this.written,
    required this.unchanged,
    required this.skipped,
  });

  /// Dateien, die neu angelegt oder geändert wurden.
  final int written;

  /// Dateien, an denen sich nichts geändert hat (werden nicht neu geschrieben,
  /// damit das Sync-Werkzeug keine Änderung meldet).
  final int unchanged;

  /// Titel der Bücher, deren Datei keinen vollständigen Readmem-Block mehr hat;
  /// diese Dateien bleiben unberührt.
  final List<String> skipped;
}

/// Schreibt die Bibliothek als Markdown in einen Unterordner "Readmem" des
/// gewählten Obsidian-Vaults: eine Datei pro Buch.
class ObsidianExportService extends ChangeNotifier {
  ObsidianExportService({required this.library, required this.prefs, required this.access}) {
    final id = prefs.getString(_folderIdKey);
    final name = prefs.getString(_folderNameKey);
    if (id != null && name != null) _folder = (id: id, name: name);
    final last = prefs.getInt(_lastExportKey);
    if (last != null) _lastExportAt = DateTime.fromMillisecondsSinceEpoch(last);
  }

  /// Name des Unterordners im Vault; in jeder Sprache gleich.
  static const subfolder = 'Readmem';

  static const _folderIdKey = 'obsidianFolderId';
  static const _folderNameKey = 'obsidianFolderName';
  static const _fileNamesKey = 'obsidianFileNames';
  static const _lastExportKey = 'obsidianLastExportAt';

  final LibraryStore library;
  final SharedPreferences prefs;
  final VaultFolderAccess access;

  PickedFolder? _folder;
  DateTime? _lastExportAt;
  bool _busy = false;

  /// Der gewählte Vault-Ordner; null, solange keiner gewählt ist.
  PickedFolder? get folder => _folder;
  DateTime? get lastExportAt => _lastExportAt;
  bool get busy => _busy;

  /// Lässt den Vault-Ordner wählen. Ist der gewählte Ordner kein Vault,
  /// entscheidet [whenNotVault]: trotzdem nehmen, neu wählen oder abbrechen
  /// (ohne Rückfrage wird er genommen). Ein anderer Ordner beginnt ohne die
  /// bisherige Zuordnung von Büchern zu Dateien. Gibt false bei Abbruch zurück.
  Future<bool> chooseFolder({
    Future<NotVaultChoice> Function(PickedFolder folder, VaultCheck check)? whenNotVault,
  }) async {
    while (true) {
      final picked = await access.pickFolder();
      if (picked == null) return false;
      if (whenNotVault != null) {
        VaultCheck? check;
        try {
          check = await access.checkVault(picked.id);
        } catch (_) {
          check = null; // Prüfen ging nicht: nicht im Weg stehen.
        }
        if (check != null && !check.isVault) {
          switch (await whenNotVault(picked, check)) {
            case NotVaultChoice.useAnyway:
              break;
            case NotVaultChoice.pickAgain:
              continue;
            case NotVaultChoice.cancel:
              return false;
          }
        }
      }
      await _useFolder(picked);
      return true;
    }
  }

  Future<void> _useFolder(PickedFolder picked) async {
    if (picked.id != _folder?.id) {
      await prefs.remove(_fileNamesKey);
      await prefs.remove(_lastExportKey);
      _lastExportAt = null;
    }
    _folder = picked;
    await prefs.setString(_folderIdKey, picked.id);
    await prefs.setString(_folderNameKey, picked.name);
    notifyListeners();
  }

  /// Exportiert alle Bücher mit Highlights oder Notiz. Wirft
  /// [VaultFolderAccessLost], wenn der Ordner nicht mehr erreichbar ist.
  Future<ObsidianExportResult> export() async {
    final folder = _folder;
    if (folder == null) throw const VaultFolderAccessLost();
    _busy = true;
    notifyListeners();
    try {
      final existing = await access.readMarkdownFiles(folder.id, subfolder);
      final plan = planObsidianExport(
        books: library.sortedBooks(LibrarySort.added),
        highlightsOf: library.highlightsOf,
        existing: existing,
        fileNames: _loadFileNames(),
      );
      await access.writeFiles(folder.id, subfolder, plan.files);
      await prefs.setString(
          _fileNamesKey, jsonEncode(plan.fileNames.map((id, name) => MapEntry('$id', name))));
      _lastExportAt = DateTime.now();
      await prefs.setInt(_lastExportKey, _lastExportAt!.millisecondsSinceEpoch);
      return plan.result;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Map<int, String> _loadFileNames() {
    final raw = prefs.getString(_fileNamesKey);
    if (raw == null) return {};
    try {
      return {
        for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map<String, dynamic>).entries)
          if (int.tryParse(key) case final id? when value is String) id: value,
      };
    } on FormatException {
      return {};
    }
  }
}

/// Was ein Export schreibt: Dateien (Name → Inhalt), die neue Zuordnung von
/// Buch-ID zu Dateiname und das Ergebnis für die Anzeige.
typedef ObsidianExportPlan = ({
  Map<String, String> files,
  Map<int, String> fileNames,
  ObsidianExportResult result,
});

/// Plant einen Export, ohne etwas zu schreiben.
///
/// Ein Buch behält den Dateinamen, den es beim ersten Export bekam, auch wenn
/// sich Titel oder Autor ändern. Fehlt die Zuordnung (neues Gerät, andere
/// Installation), findet der Export die Datei über `readmem_id` im Frontmatter
/// oder über den Namen. Eine Datei ohne Readmem-Block gehört dem Nutzer und
/// wird nie überschrieben; ein neues Buch weicht dann auf "Name (2).md" aus.
@visibleForTesting
ObsidianExportPlan planObsidianExport({
  required List<Book> books,
  required List<Highlight> Function(int bookId) highlightsOf,
  required Map<String, String> existing,
  required Map<int, String> fileNames,
}) {
  // Dateisysteme unterscheiden Groß- und Kleinschreibung oft nicht.
  final existingByKey = {for (final name in existing.keys) name.toLowerCase(): name};
  String? existingName(String name) => existingByKey[name.toLowerCase()];

  final byId = [...books]..sort((a, b) => a.id!.compareTo(b.id!));
  final bookIds = {for (final b in byId) b.id!};
  // Gelöschte Bücher geben ihren Namen nicht frei: Ihre Datei bleibt liegen.
  final names = Map<int, String>.of(fileNames);
  final taken = {for (final n in names.values) n.toLowerCase()};

  int? idInFile(String name) => obsidianReadmemId(existing[existingName(name)] ?? '');

  final files = <String, String>{};
  var unchanged = 0;
  final skipped = <String>[];

  for (final book in byId) {
    final highlights = highlightsOf(book.id!);
    var name = names[book.id];
    if (name != null && existingName(name) == null) {
      // Datei umbenannt oder gelöscht? Über readmem_id wiederfinden.
      final moved = existing.entries
          .where((e) => obsidianReadmemId(e.value) == book.id && hasObsidianBlock(e.value))
          .map((e) => e.key)
          .where((n) => !taken.contains(n.toLowerCase()) || n.toLowerCase() == name!.toLowerCase())
          .firstOrNull;
      if (moved != null) {
        taken.remove(name.toLowerCase());
        name = moved;
        taken.add(name.toLowerCase());
      }
    }
    if (name == null) {
      if (!hasObsidianContent(book, highlights)) continue;
      final byIdFile = existing.entries
          .where((e) =>
              obsidianReadmemId(e.value) == book.id &&
              hasObsidianBlock(e.value) &&
              !taken.contains(e.key.toLowerCase()))
          .map((e) => e.key)
          .firstOrNull;
      name = byIdFile ?? _freeName(book, existing, existingName, taken, idInFile);
      taken.add(name.toLowerCase());
    }
    names[book.id!] = name;

    final block = renderObsidianBlock(book, highlights);
    final current = existing[existingName(name)];
    if (current == null) {
      // Gelöschte Datei: neu anlegen, aber nicht für ein Buch ohne Inhalt.
      if (hasObsidianContent(book, highlights)) files[name] = renderNewObsidianFile(book, highlights);
      continue;
    }
    final merged = replaceObsidianBlock(current, block);
    if (merged == null) {
      skipped.add(book.title);
    } else if (merged == current) {
      unchanged++;
    } else {
      files[existingName(name)!] = merged;
    }
  }

  names.removeWhere((id, _) => !bookIds.contains(id));
  return (
    files: files,
    fileNames: names,
    result: ObsidianExportResult(written: files.length, unchanged: unchanged, skipped: skipped),
  );
}

/// Ein Dateiname für ein Buch ohne bisherige Datei: "Autor – Titel.md", bei
/// Bedarf mit " (2)", " (3)" … Eine vorhandene Datei mit Readmem-Block und
/// ohne fremde readmem_id wird übernommen (etwa nach einer Neuinstallation).
String _freeName(
  Book book,
  Map<String, String> existing,
  String? Function(String) existingName,
  Set<String> taken,
  int? Function(String) idInFile,
) {
  final base = obsidianFileBaseName(book);
  for (var n = 1;; n++) {
    final candidate = n == 1 ? '$base.md' : '$base ($n).md';
    if (taken.contains(candidate.toLowerCase())) continue;
    final found = existingName(candidate);
    if (found == null) return candidate;
    final content = existing[found]!;
    final owner = idInFile(candidate);
    if (hasObsidianBlock(content) && (owner == null || owner == book.id)) return found;
  }
}

/// Die `readmem_id` aus dem Frontmatter einer Datei; null, wenn es keine gibt.
int? obsidianReadmemId(String content) {
  final match = RegExp(r'^---\r?\n([\s\S]*?)\r?\n---').firstMatch(content);
  if (match == null) return null;
  final line = RegExp(r'^readmem_id:\s*"?(\d+)"?\s*$', multiLine: true).firstMatch(match.group(1)!);
  return line == null ? null : int.parse(line.group(1)!);
}

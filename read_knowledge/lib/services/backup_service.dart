import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_files.dart';
import '../data/library_store.dart';
import '../data/models.dart';
import '../data/settings_store.dart';
import 'backup_format.dart';

/// Hier liegt das Passwort für verschlüsselte Sicherungen, damit spätere
/// automatische Sicherungen ohne Nachfrage verschlüsseln können.
abstract class PasswordVault {
  Future<String?> read();
  Future<void> write(String password);
  Future<void> delete();
}

/// Schlüsselbund (iOS) bzw. Keystore (Android). Verschwindet beim Löschen der
/// App; nach einer Neuinstallation fragt die App das Passwort neu ab.
class SecurePasswordVault implements PasswordVault {
  static const _key = 'backupPassword';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null; // Kein Zugriff (z. B. nach Geräteumzug): neu abfragen.
    }
  }

  @override
  Future<void> write(String password) => _storage.write(key: _key, value: password);

  @override
  Future<void> delete() => _storage.delete(key: _key);
}

/// Lädt das Bild eines Covers aus dem Netz; null, wenn es nicht geht.
typedef CoverLoader = Future<CoverImage?> Function(String url);

/// Erstellt Sicherungen und stellt sie wieder her.
class BackupService extends ChangeNotifier {
  BackupService({
    required this.library,
    required this.settings,
    required this.prefs,
    required this.vault,
    required this.tempPath,
    this.documentsPathOverride,
    CoverLoader? loadRemoteCover,
    this.appVersion = '',
    String? platform,
  })  : _loadRemoteCover = loadRemoteCover ?? loadCachedCover,
        platform = platform ?? Platform.operatingSystem;

  final LibraryStore library;
  final SettingsStore settings;
  final PasswordVault vault;

  /// Ordner für die erzeugte Datei, bevor sie geteilt wird.
  final String tempPath;
  final String appVersion;
  final String platform;
  final SharedPreferences prefs;

  /// Ersetzt [appDocumentsPath], etwa in Tests.
  final String? documentsPathOverride;
  final CoverLoader _loadRemoteCover;

  static const _protectedKey = 'backupProtected';
  static const _lastBackupKey = 'lastBackupAt';

  String get documentsPath => documentsPathOverride ?? appDocumentsPath;

  /// Vor jedem Wiederherstellen wird die bisherige Bibliothek hier gesichert.
  File get _safetyFile => File(p.join(documentsPath, 'backups', 'before-restore.zip'));

  DateTime? _safetyCopyAt;

  /// Zeitpunkt der Sicherheitskopie vor dem letzten Wiederherstellen; null,
  /// wenn es keine gibt (dann lässt sich nichts rückgängig machen).
  DateTime? get safetyCopyAt => _safetyCopyAt;

  Future<void> init() async {
    final file = _safetyFile;
    _safetyCopyAt = await file.exists() ? await file.lastModified() : null;
    notifyListeners();
  }

  /// Ob Sicherungen mit Passwort verschlüsselt werden.
  bool get passwordProtected => prefs.getBool(_protectedKey) ?? false;

  /// Zeitpunkt der letzten Sicherung, die der Nutzer gespeichert hat.
  DateTime? get lastBackupAt {
    final ms = prefs.getInt(_lastBackupKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<String?> storedPassword() => vault.read();

  /// Schaltet die Verschlüsselung ein ([password] gesetzt) oder aus (null).
  Future<void> setPassword(String? password) async {
    if (password == null) {
      await vault.delete();
      await prefs.setBool(_protectedKey, false);
    } else {
      await vault.write(password);
      await prefs.setBool(_protectedKey, true);
    }
    notifyListeners();
  }

  Future<void> markBackedUp([DateTime? when]) async {
    await prefs.setInt(_lastBackupKey, (when ?? DateTime.now()).millisecondsSinceEpoch);
    notifyListeners();
  }

  /// Sammelt alles, was in eine Sicherung gehört.
  Future<BackupContents> collect() async {
    final books = library.sortedBooks(LibrarySort.added).reversed.toList();
    final covers = <int, CoverImage>{};
    await Future.wait([
      for (final book in books)
        if (book.coverUrl case final url? when url.isNotEmpty)
          _loadCover(url).then((cover) {
            if (cover != null) covers[book.id!] = cover;
          }),
    ]);
    return BackupContents(
      createdAt: DateTime.now(),
      appVersion: appVersion,
      platform: platform,
      books: books,
      highlights: [
        for (final book in books) ...library.highlightsOf(book.id!).reversed,
      ],
      settings: settings.toBackup(),
      covers: covers,
    );
  }

  Future<CoverImage?> _loadCover(String url) async {
    if (isRemoteCover(url)) return _loadRemoteCover(url);
    try {
      final file = File(_resolve(url));
      return CoverImage(await file.readAsBytes(), extension: _extension(file.path));
    } catch (_) {
      return null; // Foto fehlt: das Buch kommt ohne Cover in die Sicherung.
    }
  }

  /// Schreibt eine Sicherung als Datei, verschlüsselt mit [password], wenn
  /// eines angegeben ist. Ältere, schon geteilte Dateien werden aufgeräumt.
  Future<File> createBackupFile({String? password}) async {
    final contents = await collect();
    var bytes = encodeBackup(contents);
    if (password != null) bytes = await encryptBackup(bytes, password);
    final dir = Directory(p.join(tempPath, 'backup'));
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, backupFileName(contents.createdAt, encrypted: password != null)));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Öffnet eine Sicherung. Ist sie verschlüsselt, wird immer [askPassword]
  /// gefragt (`wrong`: das zuletzt eingegebene war falsch), bis es passt.
  /// Gibt null zurück, wenn der Nutzer abbricht.
  ///
  /// Das im [vault] gespeicherte Passwort wird hier absichtlich nicht benutzt:
  /// Es dient nur dem Verschlüsseln neuer Sicherungen. Wer wiederherstellt,
  /// muss das Passwort kennen, auch auf dem Telefon, auf dem es gesetzt wurde.
  Future<BackupContents?> open(
    Uint8List bytes, {
    required Future<String?> Function(bool wrong) askPassword,
  }) async {
    if (!isEncryptedBackup(bytes)) return decodeBackup(bytes);
    var wrong = false;
    while (true) {
      final password = await askPassword(wrong);
      if (password == null) return null;
      try {
        return decodeBackup(await decryptBackup(bytes, password));
      } on BackupException catch (e) {
        if (e.error != BackupError.wrongPassword) rethrow;
        wrong = true;
      }
    }
  }

  /// Ersetzt die Bibliothek durch [contents]. Vorher wird die bisherige
  /// Bibliothek als Sicherheitskopie gespeichert ([undoRestore]).
  Future<void> restore(BackupContents contents, {bool keepSafetyCopy = true}) async {
    if (keepSafetyCopy) {
      final current = encodeBackup(await collect());
      await _safetyFile.parent.create(recursive: true);
      await _safetyFile.writeAsBytes(current, flush: true);
      _safetyCopyAt = DateTime.now();
    }

    // Coverbilder werden zu Dateien der App; auch geladene Cover, damit sie
    // bleiben, falls es die Adresse im Netz nicht mehr gibt.
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final books = <Book>[];
    for (final book in contents.books) {
      final cover = contents.covers[book.id];
      if (cover != null) {
        final relative = p.join(coversDirName, 'book-${book.id}-$stamp.${cover.extension}');
        final file = File(p.join(documentsPath, relative));
        await file.parent.create(recursive: true);
        await file.writeAsBytes(cover.bytes, flush: true);
        book.coverUrl = relative;
      }
      books.add(book);
    }
    await library.replaceAll(books, contents.highlights);
    await settings.restoreBackup(contents.settings);
    await _removeUnusedCovers();
    notifyListeners();
  }

  /// Stellt die Bibliothek wieder her, wie sie vor dem letzten Wiederherstellen war.
  Future<void> undoRestore() async {
    final file = _safetyFile;
    if (!await file.exists()) return;
    await restore(decodeBackup(await file.readAsBytes()), keepSafetyCopy: false);
    await file.delete();
    _safetyCopyAt = null;
    notifyListeners();
  }

  /// Wie [resolveAppFile], aber relativ zu [documentsPath].
  String _resolve(String stored) => p.isAbsolute(stored) ? stored : p.join(documentsPath, stored);

  /// Löscht Coverbilder, auf die kein Buch mehr zeigt.
  Future<void> _removeUnusedCovers() async {
    // Aufräumen darf das Wiederherstellen nicht scheitern lassen.
    try {
      await _deleteUnreferencedCovers();
    } catch (e) {
      debugPrint('Cover aufräumen: $e');
    }
  }

  Future<void> _deleteUnreferencedCovers() async {
    final dir = Directory(p.join(documentsPath, coversDirName));
    if (!await dir.exists()) return;
    final used = {
      for (final book in library.sortedBooks(LibrarySort.added))
        if (book.coverUrl case final url? when !isRemoteCover(url))
          p.normalize(_resolve(url)),
    };
    await for (final entity in dir.list()) {
      if (entity is File && !used.contains(p.normalize(entity.path))) {
        await entity.delete();
      }
    }
  }
}

/// "Readmem-Backup-2026-12-04-1830.zip"; verschlüsselt mit der Endung ".readmem",
/// weil es dann kein lesbares ZIP-Archiv mehr ist.
String backupFileName(DateTime at, {bool encrypted = false}) {
  String two(int n) => n.toString().padLeft(2, '0');
  final stamp = '${at.year}-${two(at.month)}-${two(at.day)}-${two(at.hour)}${two(at.minute)}';
  return 'Readmem-Backup-$stamp.${encrypted ? 'readmem' : 'zip'}';
}

/// Holt ein Cover aus dem Bildspeicher der App (dort legt es die Anzeige ab)
/// oder lädt es neu.
Future<CoverImage?> loadCachedCover(String url) async {
  try {
    final cache = DefaultCacheManager();
    final info = await cache.getFileFromCache(url) ??
        await cache.downloadFile(url).timeout(const Duration(seconds: 15));
    return CoverImage(await info.file.readAsBytes(), extension: _extension(info.file.path));
  } catch (_) {
    return null; // Offline oder Cover nicht mehr da: Die Adresse bleibt erhalten.
  }
}

String _extension(String path) {
  final ext = p.extension(path).replaceFirst('.', '').toLowerCase();
  return const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(ext) ? ext : 'jpg';
}

// Sicherung: Dateiformat, Verschlüsselung, Wiederherstellen mit Rückgängig und
// die Abläufe in den Einstellungen.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:read_knowledge/data/app_files.dart';
import 'package:read_knowledge/data/database.dart';
import 'package:read_knowledge/data/library_store.dart';
import 'package:read_knowledge/data/models.dart';
import 'package:read_knowledge/data/settings_store.dart';
import 'package:read_knowledge/main.dart';
import 'package:read_knowledge/screens/backup_actions.dart';
import 'package:read_knowledge/screens/settings_screen.dart';
import 'package:read_knowledge/services/backup_format.dart';
import 'package:read_knowledge/services/backup_service.dart';
import 'package:read_knowledge/services/obsidian_export.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_database.dart';

/// Einstellungen des laufenden Tests, auch für den Obsidian-Export.
late SharedPreferences settingsPrefs;

final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 1, 2, 3, 4]);
final jpgBytes = Uint8List.fromList([0xff, 0xd8, 0xff, 9, 8, 7]);

BackupContents sampleContents() => BackupContents(
      createdAt: DateTime(2026, 12, 4, 18, 30),
      appVersion: '0.1.12',
      platform: 'android',
      books: [
        Book(
          id: 7,
          title: 'Der Zauberberg',
          authors: 'Thomas Mann',
          isbn: '9783596294336',
          year: 1924,
          source: BookSource.dnb,
          note: 'Großartig',
          tags: ['Klassiker', 'Zeit'],
          startDate: DateTime(2026, 10, 1),
          endDate: DateTime(2026, 11, 14),
          addedAt: DateTime(2026, 9, 30, 12, 15),
          coverUrl: 'https://covers.openlibrary.org/b/id/1-L.jpg',
        ),
        Book(id: 9, title: 'Eigenes Foto', addedAt: DateTime(2026, 10, 2)),
      ],
      highlights: [
        Highlight(
          bookId: 7,
          text: 'Die Zeit ist ein Geheimnis.',
          page: 42,
          note: 'Notiz',
          tags: ['Zeit'],
          createdAt: DateTime(2026, 10, 20, 21, 5),
        ),
        Highlight(bookId: 9, text: '„Zitat“ mit ü', createdAt: DateTime(2026, 11, 1)),
      ],
      settings: {'language': 'es', 'theme': 'dark', 'librarySort': 'title', 'shareIncludeNote': false},
      covers: {7: CoverImage(jpgBytes), 9: CoverImage(pngBytes, extension: 'png')},
    );

void main() {
  group('Dateiformat', () {
    test('Hin und zurück bleibt alles erhalten', () {
      final read = decodeBackup(encodeBackup(sampleContents()));
      expect(read.createdAt, DateTime(2026, 12, 4, 18, 30));
      expect(read.appVersion, '0.1.12');
      expect(read.platform, 'android');
      expect(read.books, hasLength(2));
      final book = read.books.first;
      expect(book.id, 7);
      expect(book.title, 'Der Zauberberg');
      expect(book.authors, 'Thomas Mann');
      expect(book.isbn, '9783596294336');
      expect(book.year, 1924);
      expect(book.source, BookSource.dnb);
      expect(book.note, 'Großartig');
      expect(book.tags, ['Klassiker', 'Zeit']);
      expect(book.startDate, DateTime(2026, 10, 1));
      expect(book.endDate, DateTime(2026, 11, 14));
      expect(book.addedAt, DateTime(2026, 9, 30, 12, 15));
      expect(book.coverUrl, 'https://covers.openlibrary.org/b/id/1-L.jpg');
      expect(read.books.last.coverUrl, isNull);

      expect(read.highlights, hasLength(2));
      final h = read.highlights.first;
      expect(h.bookId, 7);
      expect(h.text, 'Die Zeit ist ein Geheimnis.');
      expect(h.page, 42);
      expect(h.note, 'Notiz');
      expect(h.tags, ['Zeit']);
      expect(h.createdAt, DateTime(2026, 10, 20, 21, 5));
      expect(read.highlights.last.text, '„Zitat“ mit ü');

      expect(read.settings['theme'], 'dark');
      expect(read.covers[7]!.bytes, jpgBytes);
      expect(read.covers[9]!.bytes, pngBytes);
      expect(read.covers[9]!.extension, 'png');
    });

    test('Das Archiv ist lesbar: Manifest, Bibliothek, Einstellungen, Cover', () {
      final archive = ZipDecoder().decodeBytes(encodeBackup(sampleContents()));
      expect(archive.files.map((f) => f.name).toSet(), {
        'manifest.json',
        'library.json',
        'settings.json',
        'covers/book-7.jpg',
        'covers/book-9.png',
      });
      final manifest = jsonDecode(utf8.decode(archive.findFile('manifest.json')!.content));
      expect(manifest['format'], 'readmem-backup');
      expect(manifest['formatVersion'], backupFormatVersion);
      expect(manifest['books'], 2);
      expect(manifest['highlights'], 2);
    });

    test('Andere Dateien werden als "keine Sicherung" erkannt', () {
      expect(
        () => decodeBackup(Uint8List.fromList(utf8.encode('Hallo'))),
        throwsA(isA<BackupException>().having((e) => e.error, 'error', BackupError.notABackup)),
      );
      final otherZip = ZipEncoder().encodeBytes(Archive()..add(ArchiveFile.string('a.txt', 'x')));
      expect(
        () => decodeBackup(otherZip),
        throwsA(isA<BackupException>().having((e) => e.error, 'error', BackupError.notABackup)),
      );
    });

    Uint8List withManifest(Map<String, Object?> changes, {String? library}) {
      final archive = ZipDecoder().decodeBytes(encodeBackup(sampleContents()));
      final out = Archive();
      for (final file in archive.files) {
        if (file.name == 'manifest.json') {
          final manifest = jsonDecode(utf8.decode(file.content)) as Map<String, Object?>;
          out.add(ArchiveFile.string(file.name, jsonEncode({...manifest, ...changes})));
        } else if (file.name == 'library.json' && library != null) {
          out.add(ArchiveFile.string(file.name, library));
        } else {
          out.add(ArchiveFile.bytes(file.name, file.content));
        }
      }
      return ZipEncoder().encodeBytes(out);
    }

    test('Sicherungen aus einer neueren App-Version werden abgelehnt', () {
      expect(
        () => decodeBackup(withManifest({'formatVersion': backupFormatVersion + 1})),
        throwsA(isA<BackupException>().having((e) => e.error, 'error', BackupError.tooNew)),
      );
    });

    test('Beschädigte Bibliothek wird gemeldet', () {
      expect(
        () => decodeBackup(withManifest({}, library: '{"books": [], "highlights": [{"bookId": 3, "text": "x"}]}')),
        throwsA(isA<BackupException>().having((e) => e.error, 'error', BackupError.damaged)),
      );
      expect(
        () => decodeBackup(withManifest({}, library: 'kein JSON')),
        throwsA(isA<BackupException>().having((e) => e.error, 'error', BackupError.damaged)),
      );
    });

    test('Dateiname mit Datum und Uhrzeit', () {
      expect(backupFileName(DateTime(2026, 12, 4, 8, 5)), 'Readmem-Backup-2026-12-04-0805.zip');
      expect(backupFileName(DateTime(2026, 12, 4, 18, 30), encrypted: true),
          'Readmem-Backup-2026-12-04-1830.readmem');
    });
  });

  group('Verschlüsselung', () {
    test('Mit dem richtigen Passwort lässt sich die Sicherung öffnen', () async {
      final plain = encodeBackup(sampleContents());
      final encrypted = await encryptBackup(plain, 'geheim', rounds: 1000);
      expect(isEncryptedBackup(encrypted), isTrue);
      expect(isEncryptedBackup(plain), isFalse);
      // Kein Klartext in der verschlüsselten Datei.
      expect(latin1.decode(encrypted, allowInvalid: true).contains('Zauberberg'), isFalse);
      final read = decodeBackup(await decryptBackup(encrypted, 'geheim'));
      expect(read.books.first.title, 'Der Zauberberg');
    });

    test('Falsches Passwort wird erkannt', () async {
      final encrypted = await encryptBackup(encodeBackup(sampleContents()), 'geheim', rounds: 1000);
      expect(
        () => decryptBackup(encrypted, 'falsch'),
        throwsA(isA<BackupException>().having((e) => e.error, 'error', BackupError.wrongPassword)),
      );
      expect(
        () => decodeBackup(encrypted),
        throwsA(isA<BackupException>().having((e) => e.error, 'error', BackupError.wrongPassword)),
      );
    });
  });

  group('Coverpfade', () {
    test('Alte absolute Pfade werden relativ', () {
      expect(
        relativeCoverPath('/var/mobile/Containers/Data/Application/ABC/Documents/covers/cover_1.jpg'),
        'covers/cover_1.jpg',
      );
      expect(relativeCoverPath('https://example.org/c.jpg'), isNull);
      expect(relativeCoverPath('covers/cover_1.jpg'), isNull);
    });

    test('Die Migration schreibt nur lokale, absolute Pfade um', () async {
      final db = FakeDatabase();
      await db.insert('books', {'cover_url': '/data/user/0/app/app_flutter/covers/cover_5.jpg'});
      await db.insert('books', {'cover_url': 'https://example.org/c.jpg'});
      await db.insert('books', {'cover_url': 'covers/cover_6.jpg'});
      await migrateCoverPaths(db);
      expect(db.tables['books']!.map((r) => r['cover_url']), [
        'covers/cover_5.jpg',
        'https://example.org/c.jpg',
        'covers/cover_6.jpg',
      ]);
    });
  });

  group('Sichern und Wiederherstellen', () {
    late Directory dir;
    late LibraryStore library;
    late SettingsStore settings;
    late BackupService service;
    late MemoryVault vault;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'language': 'de'});
      final prefs = await SharedPreferences.getInstance();
      settingsPrefs = prefs;
    settingsPrefs = prefs;
      dir = Directory.systemTemp.createTempSync('readmem_backup');
      settings = SettingsStore(prefs);
      library = LibraryStore(FakeDatabase());
      vault = MemoryVault();
      service = BackupService(
        library: library,
        settings: settings,
        prefs: prefs,
        vault: vault,
        tempPath: p.join(dir.path, 'tmp'),
        documentsPathOverride: p.join(dir.path, 'docs'),
        loadRemoteCover: (url) async => CoverImage(jpgBytes),
        appVersion: '0.1.12',
        platform: 'ios',
      );
    });

    tearDown(() => dir.deleteSync(recursive: true));

    /// Ein Buch mit eigenem Coverfoto und eines mit Cover aus dem Netz.
    Future<void> seed() async {
      final photo = File(p.join(dir.path, 'docs', 'covers', 'cover_1.jpg'))
        ..createSync(recursive: true)
        ..writeAsBytesSync(pngBytes);
      final own = await library.addBook(Book(title: 'Eigenes', coverUrl: 'covers/cover_1.jpg'));
      expect(photo.existsSync(), isTrue);
      final remote = await library.addBook(Book(title: 'Geladen', coverUrl: 'https://example.org/c.jpg'));
      await library.saveHighlight(Highlight(bookId: own.id!, text: 'eins'));
      await library.saveHighlight(Highlight(bookId: remote.id!, text: 'zwei', page: 3));
    }

    test('Sammeln nimmt Cover, Highlights und Einstellungen mit', () async {
      await seed();
      final contents = await service.collect();
      expect(contents.books.map((b) => b.title), ['Eigenes', 'Geladen']);
      expect(contents.highlights.map((h) => h.text), ['eins', 'zwei']);
      final own = contents.books.first.id!;
      final remote = contents.books.last.id!;
      expect(contents.covers[own]!.bytes, pngBytes);
      expect(contents.covers[own]!.extension, 'jpg');
      expect(contents.covers[remote]!.bytes, jpgBytes);
      expect(contents.settings['language'], 'de');
      expect(contents.platform, 'ios');
    });

    test('Datei mit Passwort ist verschlüsselt und lässt sich öffnen', () async {
      await seed();
      final file = await service.createBackupFile(password: 'geheim');
      expect(p.extension(file.path), '.readmem');
      final bytes = await file.readAsBytes();
      expect(isEncryptedBackup(bytes), isTrue);

      // Auch mit gespeichertem Passwort wird gefragt: Abbrechen öffnet nichts.
      vault.password = 'geheim';
      var asked = 0;
      var read = await service.open(bytes, askPassword: (_) async {
        asked++;
        return null;
      });
      expect(read, isNull);
      expect(asked, 1);

      // Erst falsch, dann richtig eingegeben.
      final answers = ['falsch', 'geheim'];
      final wrongFlags = <bool>[];
      read = await service.open(bytes, askPassword: (wrong) async {
        wrongFlags.add(wrong);
        return answers.removeAt(0);
      });
      expect(read!.highlights, hasLength(2));
      expect(wrongFlags, [false, true]);

      // Abbrechen gibt null.
      expect(await service.open(bytes, askPassword: (_) async => null), isNull);
    });

    test('Wiederherstellen ersetzt die Bibliothek; Rückgängig holt sie zurück', () async {
      await seed();
      await service.restore(sampleContents());

      expect(library.books.map((b) => b.title).toSet(), {'Der Zauberberg', 'Eigenes Foto'});
      final zauberberg = library.books.firstWhere((b) => b.title == 'Der Zauberberg');
      expect(zauberberg.id, 7);
      expect(library.highlightsOf(7).single.page, 42);
      // Cover sind jetzt Dateien der App, relativ gespeichert.
      expect(zauberberg.coverUrl, startsWith('covers/book-7-'));
      expect(File(p.join(dir.path, 'docs', zauberberg.coverUrl!)).readAsBytesSync(), jpgBytes);
      // Das alte Coverfoto gehört zu keinem Buch mehr und ist gelöscht.
      expect(File(p.join(dir.path, 'docs', 'covers', 'cover_1.jpg')).existsSync(), isFalse);
      expect(settings.locale, const Locale('es'));
      expect(settings.themeMode, ThemeMode.dark);
      expect(service.safetyCopyAt, isNotNull);

      await service.undoRestore();
      expect(library.books.map((b) => b.title).toSet(), {'Eigenes', 'Geladen'});
      final own = library.books.firstWhere((b) => b.title == 'Eigenes');
      expect(File(p.join(dir.path, 'docs', own.coverUrl!)).readAsBytesSync(), pngBytes);
      expect(library.highlightsOf(own.id!).single.text, 'eins');
      expect(settings.locale, const Locale('de'));
      expect(service.safetyCopyAt, isNull);
    });
  });

  group('Einstellungen', () {
    late Directory dir;
    late LibraryStore library;
    late SettingsStore settings;
    late BackupService service;
    late List<ShareParams> shared;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'language': 'en'});
      final prefs = await SharedPreferences.getInstance();
      settingsPrefs = prefs;
    settingsPrefs = prefs;
      dir = Directory.systemTemp.createTempSync('readmem_backup_ui');
      settings = SettingsStore(prefs);
      library = LibraryStore(FakeDatabase());
      service = BackupService(
        library: library,
        settings: settings,
        prefs: prefs,
        vault: MemoryVault(),
        tempPath: dir.path,
        documentsPathOverride: dir.path,
        loadRemoteCover: (_) async => null,
      );
      shared = [];
      backupShareSink = (params) async {
        shared.add(params);
        return const ShareResult('', ShareResultStatus.success);
      };
    });

    tearDown(() => dir.deleteSync(recursive: true));

    Future<void> pumpSettings(WidgetTester tester, {Widget home = const SettingsScreen()}) async {
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: library),
          ChangeNotifierProvider.value(value: service),
        ChangeNotifierProvider(
          create: (_) => ObsidianExportService(library: library, prefs: settingsPrefs, access: FakeVaultFolder()),
        ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('de'), Locale('es')],
          localizationsDelegates: ReadKnowledgeApp.localizationsDelegates,
          home: home,
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('Sicherung speichern öffnet das Teilen-Menü mit der Datei', (tester) async {
      await library.addBook(Book(title: 'Momo'));
      await pumpSettings(tester);
      expect(find.text('Backup'), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.text('Save backup…'));
        // Datei schreiben braucht echte Zeit.
        for (var i = 0; i < 50 && shared.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
        }
      });
      await tester.pumpAndSettle();
      expect(shared, hasLength(1));
      final path = shared.single.files!.single.path;
      expect(p.basename(path), matches(RegExp(r'^Readmem-Backup-\d{4}-\d\d-\d\d-\d{4}\.zip$')));
      expect(service.lastBackupAt, isNotNull);
      expect(find.textContaining('Last backup:'), findsOneWidget);
    });

    testWidgets('Wiederherstellen fragt nach und ersetzt die Bibliothek', (tester) async {
      await library.addBook(Book(title: 'Momo'));
      final file = File(p.join(dir.path, 'in.zip'))..writeAsBytesSync(encodeBackup(sampleContents()));
      pickBackupFile = () async => XFile(file.path);
      await pumpSettings(tester);

      await tester.runAsync(() async {
        await tester.tap(find.text('Restore from backup…'));
        for (var i = 0; i < 50 && find.byType(AlertDialog).evaluate().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('Restore backup?'), findsOneWidget);
      expect(find.textContaining('2 books, 2 highlights'), findsOneWidget);

      await tester.runAsync(() async {
        await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
        for (var i = 0; i < 100 && find.text('Library restored.').evaluate().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
        }
      });
      await tester.pumpAndSettle();
      expect(library.books.map((b) => b.title), isNot(contains('Momo')));
      expect(library.bookById(7)?.title, 'Der Zauberberg');
      // Jetzt gibt es "Rückgängig" in den Einstellungen.
      await tester.scrollUntilVisible(find.text('Undo last restore'), 100);
      expect(find.text('Undo last restore'), findsOneWidget);
    });

    testWidgets('Keine Sicherung: verständliche Meldung', (tester) async {
      final file = File(p.join(dir.path, 'foto.jpg'))..writeAsBytesSync(jpgBytes);
      pickBackupFile = () async => XFile(file.path);
      await pumpSettings(tester);
      await tester.runAsync(() async {
        await tester.tap(find.text('Restore from backup…'));
        for (var i = 0; i < 50 && find.byType(AlertDialog).evaluate().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('This file is not a Readmem backup.'), findsOneWidget);
    });

    testWidgets('Passwortschutz einschalten verlangt zweimal dasselbe Passwort', (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.text('Password protection'));
      await tester.pumpAndSettle();
      // Zu kurz: Meldung schon beim Wechsel ins zweite Feld.
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'abc');
      await tester.tap(find.widgetWithText(TextFormField, 'Repeat password'));
      await tester.pumpAndSettle();
      expect(find.text('At least 4 characters'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'abcd');
      await tester.enterText(find.widgetWithText(TextFormField, 'Repeat password'), 'abce');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text("The passwords don't match."), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextFormField, 'Repeat password'), 'abcd');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(service.passwordProtected, isTrue);
      expect(await service.storedPassword(), 'abcd');

      // Ausschalten fragt nach; Abbrechen lässt den Schutz an.
      await tester.tap(find.text('Password protection'));
      await tester.pumpAndSettle();
      expect(find.text('Turn off password protection?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(service.passwordProtected, isTrue);
      expect(await service.storedPassword(), 'abcd');

      await tester.tap(find.text('Password protection'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Turn off'));
      await tester.pumpAndSettle();
      expect(service.passwordProtected, isFalse);
      expect(await service.storedPassword(), isNull);
    });
  });
}

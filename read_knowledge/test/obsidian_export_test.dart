// Obsidian-Export: welche Dateien geschrieben werden, und der Ablauf in den
// Einstellungen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:read_knowledge/data/library_store.dart';
import 'package:read_knowledge/data/models.dart';
import 'package:read_knowledge/data/settings_store.dart';
import 'package:read_knowledge/main.dart';
import 'package:read_knowledge/screens/settings_screen.dart';
import 'package:read_knowledge/services/backup_service.dart';
import 'package:read_knowledge/services/obsidian_export.dart';
import 'package:read_knowledge/services/obsidian_format.dart';
import 'package:read_knowledge/services/vault_folder.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_database.dart';

void main() {
  late SharedPreferences prefs;
  late LibraryStore library;
  late FakeVaultFolder vault;
  late ObsidianExportService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    prefs = await SharedPreferences.getInstance();
    library = LibraryStore(FakeDatabase());
    vault = FakeVaultFolder();
    service = ObsidianExportService(library: library, prefs: prefs, access: vault);
  });

  Map<String, String> files() => vault.folders[ObsidianExportService.subfolder] ?? {};

  Future<Book> bookWithHighlight(String title, {String authors = 'Thomas Mann'}) async {
    final book = await library.addBook(Book(title: title, authors: authors));
    await library.saveHighlight(Highlight(bookId: book.id!, text: 'Zitat aus $title', page: 3));
    return book;
  }

  test('Erster Export legt eine Datei pro Buch mit Inhalt an', () async {
    await bookWithHighlight('Der Zauberberg');
    await library.addBook(Book(title: 'Leer')); // ohne Highlights und Notiz
    await service.chooseFolder();
    final result = await service.export();

    expect(result.written, 1);
    expect(files().keys, ['Thomas Mann – Der Zauberberg.md']);
    final text = files().values.single;
    expect(text, startsWith('---\ntitle: "Der Zauberberg"'));
    expect(text, contains('- "Zitat aus Der Zauberberg" ^rm-'));
    expect(text, contains('\t- p. 3'));
    expect(service.lastExportAt, isNotNull);
  });

  test('Eigener Text bleibt; unveränderte Dateien werden nicht neu geschrieben', () async {
    final book = await bookWithHighlight('Der Zauberberg');
    await service.chooseFolder();
    await service.export();
    const name = 'Thomas Mann – Der Zauberberg.md';
    vault.folders[ObsidianExportService.subfolder]![name] =
        'Meine Gedanken\n\n${files()[name]!}\nNachwort';

    vault.writes = 0;
    final same = await service.export();
    expect((same.written, same.unchanged, vault.writes), (0, 1, 0));

    await library.saveHighlight(Highlight(bookId: book.id!, text: 'Neu', createdAt: DateTime(2030)));
    final changed = await service.export();
    expect(changed.written, 1);
    expect(files()[name], startsWith('Meine Gedanken\n\n---\ntitle:'));
    expect(files()[name], contains('- "Neu" ^rm-'));
    expect(files()[name], endsWith('$obsidianBlockEnd\n\nNachwort'));
  });

  test('Datei ohne Marker bleibt unberührt und wird gemeldet', () async {
    await bookWithHighlight('Der Zauberberg');
    await service.chooseFolder();
    await service.export();
    vault.folders[ObsidianExportService.subfolder]!['Thomas Mann – Der Zauberberg.md'] = 'Alles meins';

    final result = await service.export();
    expect(result.skipped, ['Der Zauberberg']);
    expect(files()['Thomas Mann – Der Zauberberg.md'], 'Alles meins');
  });

  test('Fremde Datei mit gleichem Namen: neues Buch weicht auf "(2)" aus', () async {
    vault.folders[ObsidianExportService.subfolder] = {'Thomas Mann – Der Zauberberg.md': 'Eigene Notiz'};
    await bookWithHighlight('Der Zauberberg');
    await service.chooseFolder();
    await service.export();
    expect(files().keys, containsAll(['Thomas Mann – Der Zauberberg.md', 'Thomas Mann – Der Zauberberg (2).md']));
    expect(files()['Thomas Mann – Der Zauberberg.md'], 'Eigene Notiz');
  });

  test('Titel ändert sich: das Buch behält seine Datei', () async {
    final book = await bookWithHighlight('Zauberberg');
    await service.chooseFolder();
    await service.export();
    book.title = 'Der Zauberberg';
    await library.updateBook(book);
    await service.export();
    expect(files().keys, ['Thomas Mann – Zauberberg.md']);
  });

  test('In Obsidian umbenannte Datei wird über readmem_id wiedergefunden', () async {
    final book = await bookWithHighlight('Der Zauberberg');
    await service.chooseFolder();
    await service.export();
    final folder = vault.folders[ObsidianExportService.subfolder]!;
    folder['Zauberberg.md'] = folder.remove('Thomas Mann – Der Zauberberg.md')!;

    await library.saveHighlight(Highlight(bookId: book.id!, text: 'Neu', createdAt: DateTime(2030)));
    await service.export();
    expect(folder.keys, ['Zauberberg.md']);
    expect(folder['Zauberberg.md'], contains('"Neu"'));
  });

  test('Nach Neuinstallation (ohne Zuordnung) wird die vorhandene Datei übernommen', () async {
    await bookWithHighlight('Der Zauberberg');
    await service.chooseFolder();
    await service.export();
    await prefs.remove('obsidianFileNames');
    final again = ObsidianExportService(library: library, prefs: prefs, access: vault);
    final result = await again.export();
    expect(files().length, 1);
    expect(result.unchanged, 1);
  });

  test('Gelöschte Datei wird beim nächsten Export neu angelegt', () async {
    await bookWithHighlight('Der Zauberberg');
    await service.chooseFolder();
    await service.export();
    vault.folders[ObsidianExportService.subfolder]!.clear();
    final result = await service.export();
    expect(result.written, 1);
    expect(files().length, 1);
  });

  test('Zwei Bücher mit gleichem Namen bekommen zwei Dateien', () async {
    await bookWithHighlight('Tagebücher');
    await bookWithHighlight('Tagebücher');
    await service.chooseFolder();
    await service.export();
    expect(files().keys.toSet(), {'Thomas Mann – Tagebücher.md', 'Thomas Mann – Tagebücher (2).md'});
    final again = await service.export();
    expect((again.written, again.unchanged), (0, 2));
  });

  test('readmem_id wird aus dem Frontmatter gelesen', () {
    expect(obsidianReadmemId('---\ntitle: x\nreadmem_id: 12\n---\nText'), 12);
    expect(obsidianReadmemId('readmem_id: 12'), isNull);
  });

  test('Verlorener Zugriff wird gemeldet', () async {
    await bookWithHighlight('Der Zauberberg');
    await service.chooseFolder();
    vault.accessLost = true;
    expect(service.export(), throwsA(isA<VaultFolderAccessLost>()));
  });

  test('Kein Vault: neu wählen, trotzdem nehmen oder abbrechen', () async {
    const root = (id: 'root', name: 'Obsidian');
    const vaultFolder = (id: 'vault-2', name: '02 Fragments');
    vault.checks['root'] = (isVault: false, vaultsInside: ['01 Diary', '02 Fragments']);
    final picks = [root, vaultFolder];
    vault.onPick = () => picks.removeAt(0);
    final asked = <VaultCheck>[];

    final ok = await service.chooseFolder(whenNotVault: (folder, check) async {
      asked.add(check);
      return NotVaultChoice.pickAgain;
    });
    expect(ok, isTrue);
    expect(asked.single.vaultsInside, ['01 Diary', '02 Fragments']);
    expect(service.folder, vaultFolder);

    vault.onPick = () => root;
    expect(await service.chooseFolder(whenNotVault: (_, _) async => NotVaultChoice.cancel), isFalse);
    expect(service.folder, vaultFolder);
    expect(await service.chooseFolder(whenNotVault: (_, _) async => NotVaultChoice.useAnyway), isTrue);
    expect(service.folder, root);
  });

  group('Einstellungen', () {
    Future<void> pumpSettings(WidgetTester tester) async {
      final settings = SettingsStore(prefs);
      final backup = BackupService(
        library: library,
        settings: settings,
        prefs: prefs,
        vault: MemoryVault(),
        tempPath: '/tmp',
        platform: 'test',
      );
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: library),
          ChangeNotifierProvider.value(value: backup),
          ChangeNotifierProvider.value(value: service),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('de'), Locale('es')],
          localizationsDelegates: ReadKnowledgeApp.localizationsDelegates,
          home: const SettingsScreen(),
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('Export ohne gewählten Ordner fragt zuerst nach dem Ordner', (tester) async {
      await bookWithHighlight('Der Zauberberg');
      await pumpSettings(tester);
      await tester.ensureVisible(find.text('Export to Obsidian'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export to Obsidian'));
      await tester.pumpAndSettle();

      expect(service.folder?.name, 'Notes');
      expect(find.text('Notes/Readmem'), findsOneWidget);
      expect(find.text('1 note updated'), findsOneWidget);
      expect(files().length, 1);
    });

    testWidgets('Abbruch der Ordnerauswahl exportiert nichts', (tester) async {
      vault.nextPick = null;
      await bookWithHighlight('Der Zauberberg');
      await pumpSettings(tester);
      await tester.ensureVisible(find.text('Export to Obsidian'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export to Obsidian'));
      await tester.pumpAndSettle();
      expect(files(), isEmpty);
    });

    testWidgets('Notizen ohne Marker werden in einem Dialog genannt', (tester) async {
      await bookWithHighlight('Der Zauberberg');
      await service.chooseFolder();
      await service.export();
      vault.folders[ObsidianExportService.subfolder]!['Thomas Mann – Der Zauberberg.md'] = 'Alles meins';
      await pumpSettings(tester);
      await tester.ensureVisible(find.text('Export to Obsidian'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export to Obsidian'));
      await tester.pumpAndSettle();
      expect(find.text('Some notes were left unchanged'), findsOneWidget);
      expect(find.textContaining('• Der Zauberberg'), findsOneWidget);
    });

    testWidgets('Kein Vault: Warnung nennt die Vaults im Ordner', (tester) async {
      vault.checks['root'] = (isVault: false, vaultsInside: ['01 Diary', '02 Fragments']);
      final picks = [(id: 'root', name: 'Obsidian'), (id: 'vault-2', name: '02 Fragments')];
      vault.onPick = () => picks.removeAt(0);
      await pumpSettings(tester);
      await tester.ensureVisible(find.text('Vault folder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vault folder'));
      await tester.pumpAndSettle();

      expect(find.text("This isn't an Obsidian vault"), findsOneWidget);
      expect(find.textContaining('• 01 Diary\n• 02 Fragments'), findsOneWidget);
      await tester.tap(find.text('Choose another folder'));
      await tester.pumpAndSettle();
      expect(find.text('02 Fragments/Readmem'), findsOneWidget);
    });
  });
}

// Oberflächentests mit einer Datenbank-Attrappe: Die Seiten werden wirklich
// aufgebaut, Layoutfehler (Überläufe) lassen die Tests scheitern.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:read_knowledge/data/library_store.dart';
import 'package:read_knowledge/data/models.dart';
import 'package:read_knowledge/data/settings_store.dart';
import 'package:read_knowledge/main.dart';
import 'package:read_knowledge/screens/add_book_screen.dart';
import 'package:read_knowledge/services/book_search.dart';
import 'package:read_knowledge/version.dart';
import 'package:read_knowledge/widgets/share_highlight_sheet.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'dnb_fixture.dart';

/// Hält Zeilen im Speicher; versteht genau die Aufrufe, die [LibraryStore] macht.
class FakeDatabase implements Database {
  final tables = <String, List<Map<String, Object?>>>{'books': [], 'highlights': []};
  int _nextId = 1;

  @override
  Future<int> insert(String table, Map<String, Object?> values,
      {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) async {
    final id = _nextId++;
    tables[table]!.add({...values, 'id': id});
    return id;
  }

  @override
  Future<int> update(String table, Map<String, Object?> values,
      {String? where, List<Object?>? whereArgs, ConflictAlgorithm? conflictAlgorithm}) async {
    expect(where, 'id = ?');
    final row = tables[table]!.firstWhere((r) => r['id'] == whereArgs!.single);
    row.addAll(values);
    return 1;
  }

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async {
    expect(where, 'id = ?');
    tables[table]!.removeWhere((r) => r['id'] == whereArgs!.single);
    return 1;
  }

  @override
  Future<List<Map<String, Object?>>> query(String table,
          {bool? distinct,
          List<String>? columns,
          String? where,
          List<Object?>? whereArgs,
          String? groupBy,
          String? having,
          String? orderBy,
          int? limit,
          int? offset}) async =>
      [...tables[table]!];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

late FakeDatabase db;
late LibraryStore library;
late SettingsStore settings;

Future<void> pumpApp(WidgetTester tester, {Widget? home}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: library),
      ],
      child: home == null
          ? const ReadKnowledgeApp()
          : MaterialApp(
              locale: settings.locale,
              supportedLocales: const [Locale('en'), Locale('de'), Locale('es')],
              localizationsDelegates: ReadKnowledgeApp.localizationsDelegates,
              home: home,
            ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Legt ein Buch mit zwei Highlights an verschiedenen Tagen an.
Future<Book> seedBook() async {
  final book = await library.addBook(Book(
    title: 'Der Zauberberg',
    authors: 'Thomas Mann',
    year: 1924,
    source: BookSource.openLibrary,
    tags: ['Klassiker'],
  ));
  await library.saveHighlight(Highlight(
    bookId: book.id!,
    text: 'Die Zeit ist ein Geheimnis.',
    createdAt: DateTime(2026, 10, 20, 21),
  ));
  await library.saveHighlight(Highlight(
    bookId: book.id!,
    text: 'Zweites Highlight mit Notiz.',
    note: 'Dazu fällt mir etwas ein.',
    tags: ['Zeit'],
    createdAt: DateTime(2026, 11, 14, 8),
  ));
  return book;
}

/// Vier Bücher, deren Reihenfolge sich je nach Sortierung unterscheidet.
Future<void> seedSortableBooks() async {
  final zeit = await library.addBook(Book(
    title: 'Zeit der Wünsche',
    authors: 'Ödön von Horváth',
    addedAt: DateTime(2026, 1, 1),
  ));
  await library.saveHighlight(
      Highlight(bookId: zeit.id!, text: 'a', createdAt: DateTime(2026, 11, 10)));
  await library.addBook(Book(
    title: 'Ärger im Paradies',
    authors: 'Ilse Aichinger',
    addedAt: DateTime(2026, 3, 1),
  ));
  final budden = await library.addBook(Book(
    title: 'Buddenbrooks',
    authors: 'Thomas Mann',
    addedAt: DateTime(2026, 2, 1),
  ));
  for (final day in [5, 6]) {
    await library.saveHighlight(
        Highlight(bookId: budden.id!, text: 'b$day', createdAt: DateTime(2026, 2, day)));
  }
  await library.addBook(Book(title: 'Anonym', addedAt: DateTime(2025, 12, 1)));
}

/// Titel der Bücher im Raster, in Lesereihenfolge (zeilenweise von links).
List<String> shownTitles(WidgetTester tester) {
  const titles = ['Zeit der Wünsche', 'Ärger im Paradies', 'Buddenbrooks', 'Anonym'];
  final shown = [
    for (final t in titles)
      if (find.text(t).evaluate().isNotEmpty) (t, tester.getTopLeft(find.text(t).last)),
  ]..sort((a, b) => a.$2.dy != b.$2.dy ? a.$2.dy.compareTo(b.$2.dy) : a.$2.dx.compareTo(b.$2.dx));
  return [for (final s in shown) s.$1];
}

/// Öffnet von der Bibliothek aus das Buch und darin das erste Highlight.
Future<void> openFirstHighlight(WidgetTester tester) async {
  await tester.tap(find.text('Thomas Mann').last);
  await tester.pumpAndSettle();
  final highlight = find.text('Die Zeit ist ein Geheimnis.');
  await tester.scrollUntilVisible(highlight, 200, scrollable: find.byType(Scrollable).first);
  // Ganz nach unten, damit der Knopf "Highlight hinzufügen" es nicht verdeckt.
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
  await tester.pumpAndSettle();
  await tester.tap(highlight);
  await tester.pumpAndSettle();
}

/// Öffnet das Menü am Highlight mit [text] und wählt [item].
Future<void> chooseInHighlightMenu(WidgetTester tester, String text, String item) async {
  final quote = find.text(text);
  await tester.scrollUntilVisible(quote, 200, scrollable: find.byType(Scrollable).first);
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
  await tester.pumpAndSettle();
  final card = find.ancestor(of: quote, matching: find.byType(Card));
  await tester.tap(find.descendant(of: card, matching: find.byIcon(Icons.more_horiz)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'de'});
    settings = SettingsStore(await SharedPreferences.getInstance());
    db = FakeDatabase();
    library = LibraryStore(db);
  });

  testWidgets('Leere Bibliothek lädt zum ersten Buch ein', (tester) async {
    await pumpApp(tester);
    expect(find.text('Bibliothek'), findsWidgets);
    expect(find.text('Deine Bibliothek ist leer'), findsOneWidget);
    expect(find.text('Buch hinzufügen'), findsOneWidget);
  });

  testWidgets('Bibliothek zeigt Buch mit Zeitraum und Zahl der Highlights', (tester) async {
    await seedBook();
    await pumpApp(tester);
    expect(find.text('Der Zauberberg'), findsWidgets);
    expect(find.text('Thomas Mann'), findsWidgets);
    expect(find.text('20. Okt. – 14. Nov. 2026'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('Buchseite: Daten werden vorgeschlagen, Highlights gezeigt', (tester) async {
    await seedBook();
    await pumpApp(tester);
    await tester.tap(find.text('Thomas Mann').last);
    await tester.pumpAndSettle();

    expect(find.text('2 Highlights'), findsOneWidget);
    expect(find.text('20. Okt. 2026'), findsOneWidget);
    expect(find.text('14. Nov. 2026'), findsWidgets);
    expect(find.text('Vorschlag aus deinen Highlights'), findsNWidgets(2));
    await tester.scrollUntilVisible(find.text('Die Zeit ist ein Geheimnis.'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Dazu fällt mir etwas ein.'), findsOneWidget);
    expect(find.text('#Zeit'), findsOneWidget);
  });

  testWidgets('Manuelles Datum ersetzt den Vorschlag und lässt sich zurücknehmen',
      (tester) async {
    final book = await seedBook();
    await pumpApp(tester);
    await tester.tap(find.text('Thomas Mann').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Begonnen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(book.startDate, DateTime(2026, 10, 5));
    expect(find.text('5. Okt. 2026'), findsOneWidget);
    expect(find.text('Vorschlag aus deinen Highlights'), findsOneWidget);
    expect(db.tables['books']!.single['start_date'],
        DateTime(2026, 10, 5).millisecondsSinceEpoch);

    await tester.tap(find.byTooltip('Zurück zum Vorschlag'));
    await tester.pumpAndSettle();
    expect(book.startDate, isNull);
    expect(find.text('20. Okt. 2026'), findsOneWidget);
  });

  testWidgets('Highlight bearbeiten: Notiz und Tag werden gespeichert', (tester) async {
    final book = await seedBook();
    await pumpApp(tester);
    await openFirstHighlight(tester);
    expect(find.text('Highlight bearbeiten'), findsOneWidget);

    final fields = find.byType(TextFormField);
    // Felder: Text, Seite, Notiz.
    await tester.enterText(fields.at(2), 'Meine Notiz');
    // Der Tag wird getippt, aber nicht bestätigt; Speichern übernimmt ihn trotzdem.
    await tester.enterText(find.byType(TextField).last, '#Stoa');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    final highlight = library.highlightsOf(book.id!).last;
    expect(highlight.note, 'Meine Notiz');
    expect(highlight.tags, ['Stoa']);
    expect(find.text('Highlight bearbeiten'), findsNothing);
    expect(library.allTags, ['Klassiker', 'Stoa', 'Zeit']);
  });

  testWidgets('Ungespeicherte Änderungen werden nicht stillschweigend verworfen',
      (tester) async {
    await seedBook();
    await pumpApp(tester);
    await openFirstHighlight(tester);

    await tester.enterText(find.byType(TextFormField).first, 'Geändert');
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Dieses Highlight verwerfen?'), findsOneWidget);
    await tester.tap(find.text('Weiter bearbeiten'));
    await tester.pumpAndSettle();
    expect(find.text('Highlight bearbeiten'), findsOneWidget);
  });

  testWidgets('Buch löschen entfernt Buch und Highlights', (tester) async {
    await seedBook();
    await pumpApp(tester);
    await tester.tap(find.text('Thomas Mann').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<bool>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Löschen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('„Der Zauberberg“'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
    await tester.pumpAndSettle();

    expect(library.isEmpty, isTrue);
    expect(db.tables['books'], isEmpty);
    expect(find.text('Deine Bibliothek ist leer'), findsOneWidget);
  });

  testWidgets('Sprache lässt sich in den Einstellungen per Dropdown umstellen', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    expect(find.text('Readmem v$appVersion'), findsOneWidget);
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Español').last);
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
    expect(settings.locale, const Locale('es'));

    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Idioma del sistema').last);
    await tester.pumpAndSettle();
    expect(settings.locale, isNull);
    // Die Testumgebung meldet Englisch (en_US) als Systemsprache.
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('Darstellung: hell, dunkel oder wie das System', (tester) async {
    Brightness brightness() =>
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

    await pumpApp(tester);
    expect(settings.themeMode, ThemeMode.system);
    expect(brightness(), Brightness.light);

    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Systemeinstellung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dunkel').last);
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);
    expect(brightness(), Brightness.dark);

    // Die Wahl bleibt nach einem Neustart erhalten.
    final reloaded = SettingsStore(await SharedPreferences.getInstance());
    expect(reloaded.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Dunkel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hell').last);
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);

    // "Systemeinstellung" folgt dem Gerät, hier einem dunkel eingestellten.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.tap(find.text('Hell'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Systemeinstellung').last);
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.system);
    expect(brightness(), Brightness.dark);
  });

  testWidgets('Seitenzahl ist freiwillig und erscheint am Highlight', (tester) async {
    final book = await seedBook();
    await pumpApp(tester);
    await openFirstHighlight(tester);

    final pageField = find.widgetWithText(TextFormField, 'Seite (optional)');
    // Nur Ziffern werden angenommen.
    await tester.enterText(pageField, 'S. 142');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    final highlight = library.highlightsOf(book.id!).last;
    expect(highlight.page, 142);
    expect(db.tables['highlights']!.firstWhere((r) => r['id'] == highlight.id)['page'], 142);
    expect(find.text('S. 142 · 20. Okt. 2026'), findsOneWidget);
    // Das andere Highlight hat keine Seite und zeigt nur das Datum.
    expect(find.text('14. Nov. 2026'), findsOneWidget);

    // Feld wieder leeren entfernt die Seitenzahl.
    await tester.tap(find.text('Die Zeit ist ein Geheimnis.'));
    await tester.pumpAndSettle();
    await tester.enterText(pageField, '');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(highlight.page, isNull);
    expect(find.text('20. Okt. 2026'), findsOneWidget);
  });

  testWidgets('Buchsuche: Treffer wählen legt das Buch an und öffnet es', (tester) async {
    final search = BookSearch(
      client: MockClient((request) async => http.Response.bytes(
            utf8.encode(jsonEncode({
              'docs': [
                {
                  'title': 'Buddenbrooks',
                  'author_name': ['Thomas Mann'],
                  'first_publish_year': 1901,
                },
              ],
            })),
            200,
          )),
    );
    await pumpApp(tester, home: AddBookScreen(search: search));
    expect(find.text('Suche in der Buchdatenbank und wähle dein Buch aus.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'budden');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('1901'), findsOneWidget);

    await tester.tap(find.text('Thomas Mann'));
    await tester.pumpAndSettle();
    expect(library.books.single.title, 'Buddenbrooks');
    expect(find.text('Highlight hinzufügen'), findsOneWidget);
    expect(find.text('Keine Highlights'), findsOneWidget);
  });

  testWidgets('Buchsuche: Treffer von Open Library und DNB in einer Liste', (tester) async {
    final search = BookSearch(
      client: MockClient((request) async => request.url.host == 'openlibrary.org'
          ? http.Response.bytes(
              utf8.encode(jsonEncode({
                'docs': [
                  {
                    'title': 'Hard Land',
                    'author_name': ['Benedict Wells'],
                    'first_publish_year': 2021,
                  },
                ],
              })),
              200,
            )
          : http.Response.bytes(utf8.encode(dnbBody), 200)),
    );
    await pumpApp(tester, home: AddBookScreen(search: search));
    await tester.enterText(find.byType(TextField), 'benedict wells');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    // Ohne Knopf: beide Kataloge sind schon gefragt.
    expect(find.text('2021'), findsOneWidget);
    expect(find.text('2024 · DNB'), findsOneWidget);
  });

  testWidgets('Buchsuche: ohne Treffer bleibt die manuelle Eingabe', (tester) async {
    final search = BookSearch(
      client: MockClient((request) async => http.Response('{"docs": []}', 200)),
    );
    await pumpApp(tester, home: AddBookScreen(search: search));
    await tester.enterText(find.byType(TextField), 'Mein Privatdruck');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kein Buch gefunden'), findsOneWidget);

    await tester.tap(find.text('Selbst eingeben'));
    await tester.pumpAndSettle();
    // Der Suchbegriff ist als Titel vorbelegt.
    expect(find.widgetWithText(TextFormField, 'Mein Privatdruck'), findsOneWidget);
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(library.books.single.source, BookSource.manual);
    expect(find.text('Highlight hinzufügen'), findsOneWidget);
  });

  testWidgets('Kleines Display mit großer Schrift: kein Überlauf', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await library.addBook(Book(
      title: 'Ein außergewöhnlich langer Buchtitel, der über mehrere Zeilen läuft',
      authors: 'Eine Autorin mit langem Namen, Ein Zweiter Autor',
    ));
    await seedBook();
    await pumpApp(tester);
    await tester.tap(find.text('Der Zauberberg').first);
    await tester.pumpAndSettle();
    expect(find.text('2 Highlights'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pumpAndSettle();
  });

  test('Sortierung der Bibliothek', () async {
    await seedSortableBooks();
    List<String> order(LibrarySort sort) => [for (final b in library.sortedBooks(sort)) b.title];
    expect(order(LibrarySort.recent),
        ['Zeit der Wünsche', 'Ärger im Paradies', 'Buddenbrooks', 'Anonym']);
    expect(order(LibrarySort.added),
        ['Ärger im Paradies', 'Buddenbrooks', 'Zeit der Wünsche', 'Anonym']);
    expect(order(LibrarySort.title),
        ['Anonym', 'Ärger im Paradies', 'Buddenbrooks', 'Zeit der Wünsche']);
    // Aichinger, Horváth, Mann; ohne Autor am Ende.
    expect(order(LibrarySort.author),
        ['Ärger im Paradies', 'Zeit der Wünsche', 'Buddenbrooks', 'Anonym']);
    expect(order(LibrarySort.highlights),
        ['Buddenbrooks', 'Zeit der Wünsche', 'Ärger im Paradies', 'Anonym']);
  });

  testWidgets('Bibliothek: Sortierung wählen und merken', (tester) async {
    await seedSortableBooks();
    await pumpApp(tester);
    expect(shownTitles(tester),
        ['Zeit der Wünsche', 'Ärger im Paradies', 'Buddenbrooks', 'Anonym']);

    await tester.tap(find.byIcon(Icons.sort));
    await tester.pumpAndSettle();
    expect(find.text('Zuletzt benutzt'), findsOneWidget);
    await tester.tap(find.widgetWithText(
        CheckedPopupMenuItem<LibrarySort>, 'Autor nach Nachname (A–Z)'));
    await tester.pumpAndSettle();
    expect(shownTitles(tester),
        ['Ärger im Paradies', 'Zeit der Wünsche', 'Buddenbrooks', 'Anonym']);

    // Die Wahl überdauert einen Neustart der App.
    final prefs = await SharedPreferences.getInstance();
    expect(SettingsStore(prefs).librarySort, LibrarySort.author);
  });

  testWidgets('Bibliothek: Suchbegriff mit dem x löschen', (tester) async {
    await seedSortableBooks();
    await pumpApp(tester);
    expect(find.byIcon(Icons.close), findsNothing);

    await tester.enterText(find.byType(TextField), 'horvath');
    await tester.pumpAndSettle();
    expect(shownTitles(tester), ['Zeit der Wünsche']);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'horvath'), findsNothing);
    expect(shownTitles(tester), hasLength(4));
  });

  testWidgets('Bibliothek: Suchbegriff wandert in die Buchsuche', (tester) async {
    await seedSortableBooks();
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'Stiller');
    await tester.pumpAndSettle();
    expect(find.text('Kein Buch passt zur Suche.'), findsOneWidget);
    expect(find.text('„Stiller“ in der Buchdatenbank suchen'), findsOneWidget);

    await tester.tap(find.text('Buch hinzufügen'));
    await tester.pumpAndSettle();
    expect(find.text('Buch suchen'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Stiller'), findsOneWidget);
  });

  testWidgets('Buchsuche: vorbelegter Begriff sucht sofort', (tester) async {
    final queries = <Uri>[];
    final search = BookSearch(
      client: MockClient((request) async {
        queries.add(request.url);
        return request.url.host == 'openlibrary.org'
            ? http.Response.bytes(
                utf8.encode(jsonEncode({
                  'docs': [
                    {'title': 'Buddenbrooks', 'author_name': ['Thomas Mann'], 'first_publish_year': 1901},
                  ],
                })),
                200,
              )
            : http.Response('', 500);
      }),
    );
    await pumpApp(tester, home: AddBookScreen(search: search, initialQuery: 'budden'));
    expect(find.text('1901'), findsOneWidget);
    expect(queries.first.queryParameters['q'], 'budden');
  });

  testWidgets('Buchsuche: Barcode scannen sucht nach der ISBN', (tester) async {
    final queries = <Uri>[];
    final search = BookSearch(
      client: MockClient((request) async {
        queries.add(request.url);
        return request.url.host == 'openlibrary.org'
            ? http.Response.bytes(
                utf8.encode(jsonEncode({
                  'docs': [
                    {'title': 'Stiller', 'author_name': ['Max Frisch'], 'first_publish_year': 1954},
                  ],
                })),
                200,
              )
            : http.Response('', 500);
      }),
    );
    await pumpApp(
      tester,
      home: AddBookScreen(search: search, scanIsbn: (_) async => '9783518366059'),
    );
    // Der Scanner hat nur einen Knopf mit Beschriftung, kein Symbol oben rechts.
    expect(find.byIcon(Icons.barcode_reader), findsOneWidget);
    await tester.tap(find.text('Barcode scannen'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '9783518366059'), findsOneWidget);
    expect(find.text('Max Frisch'), findsOneWidget);
    expect(queries.first.queryParameters['q'], '9783518366059');
  });

  group('Highlight teilen', () {
    late List<ShareParams> shared;
    setUp(() {
      shared = [];
      shareSink = (params) async => shared.add(params);
    });

    testWidgets('Ohne Notiz öffnet sich gleich das Teilen-Menü', (tester) async {
      await seedBook();
      await pumpApp(tester);
      await tester.tap(find.text('Thomas Mann').last);
      await tester.pumpAndSettle();
      await chooseInHighlightMenu(tester, 'Die Zeit ist ein Geheimnis.', 'Teilen');

      expect(find.text('Highlight teilen'), findsNothing);
      expect(shared, hasLength(1));
      expect(shared.single.text,
          '„Die Zeit ist ein Geheimnis.“\n— Thomas Mann, Der Zauberberg\n\nvia Readmem');
      expect(shared.single.subject, 'Der Zauberberg');
      expect(shared.single.sharePositionOrigin, isNotNull);
    });

    testWidgets('Mit Notiz: wählen, ob sie mitgeht; die Wahl bleibt', (tester) async {
      await seedBook();
      await pumpApp(tester);
      await tester.tap(find.text('Thomas Mann').last);
      await tester.pumpAndSettle();
      await chooseInHighlightMenu(tester, 'Zweites Highlight mit Notiz.', 'Teilen');

      expect(find.text('Highlight teilen'), findsOneWidget);
      String preview() => tester.widget<Text>(find.byKey(const Key('sharePreview'))).data!;
      expect(preview(), contains('Dazu fällt mir etwas ein.'));

      await tester.tap(find.text('Meine Notiz mitteilen'));
      await tester.pumpAndSettle();
      expect(preview(), isNot(contains('Dazu fällt mir etwas ein.')));
      expect(settings.shareIncludeNote, isFalse);
      expect(SettingsStore(await SharedPreferences.getInstance()).shareIncludeNote, isFalse);

      await tester.tap(find.widgetWithText(FilledButton, 'Teilen'));
      await tester.pumpAndSettle();
      expect(shared.single.text,
          '„Zweites Highlight mit Notiz.“\n— Thomas Mann, Der Zauberberg\n\nvia Readmem');
      expect(find.text('Highlight teilen'), findsNothing);
    });
  });
}

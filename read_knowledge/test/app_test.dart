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
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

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
      googleApiKey: '',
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

  testWidgets('Buchsuche: ohne Treffer bleibt die manuelle Eingabe', (tester) async {
    final search = BookSearch(
      googleApiKey: '',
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
}

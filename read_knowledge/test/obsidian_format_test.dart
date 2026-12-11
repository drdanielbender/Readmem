// Obsidian-Export: Markdown eines Buchs und das Ersetzen des Readmem-Blocks.
import 'package:flutter_test/flutter_test.dart';
import 'package:read_knowledge/data/models.dart';
import 'package:read_knowledge/services/obsidian_format.dart';

void main() {
  final book = Book(
    id: 7,
    title: 'Der Zauberberg',
    authors: 'Thomas Mann',
    isbn: '9783596294336',
    year: 1924,
    tags: ['Klassiker', 'lange Bücher'],
  );
  final first = Highlight(
    id: 1,
    bookId: 7,
    text: 'Die Zeit ist ein Geheimnis – wesenlos und allmächtig.',
    page: 312,
    note: 'Mann meint nicht die Uhrzeit, sondern erlebte Dauer.',
    tags: ['zeit', 'Philosophie'],
    createdAt: DateTime.utc(2026, 10, 1, 20),
  );
  final second = Highlight(
    id: 2,
    bookId: 7,
    text: 'Man ist nicht immer derselbe.',
    page: 410,
    createdAt: DateTime.utc(2026, 10, 2, 21),
  );
  String id(Highlight h) => obsidianBlockId(h);

  test('Highlight als Zitat-Punkt, darunter Notiz, Tags und Seite ohne Bezeichnung', () {
    // Die Liste ist neueste zuerst (wie in der App); der Export sortiert alt nach neu.
    expect(renderObsidianBlock(book, [second, first]), [
      obsidianBlockStart,
      '- "Die Zeit ist ein Geheimnis – wesenlos und allmächtig." ${id(first)}',
      '\t- Mann meint nicht die Uhrzeit, sondern erlebte Dauer.',
      '\t- #zeit #Philosophie',
      '\t- p. 312',
      '- "Man ist nicht immer derselbe." ${id(second)}',
      '\t- p. 410',
      obsidianBlockEnd,
    ].join('\n'));
  });

  test('Ohne Notiz, Tags und Seite bleibt nur der Punkt', () {
    final bare = Highlight(bookId: 7, text: 'Nur Text', createdAt: DateTime.utc(2026));
    expect(renderObsidianBlock(Book(id: 1, title: 'X'), [bare]),
        '$obsidianBlockStart\n- "Nur Text" ${id(bare)}\n$obsidianBlockEnd');
  });

  test('Mehrzeiliger Text bleibt im selben Punkt; Markdown am Zeilenanfang wird entschärft', () {
    final h = Highlight(
      bookId: 7,
      text: 'Erste Zeile\n# keine Überschrift\n- keine Liste',
      note: 'Gedanke\n> kein Zitat\n1. keine Aufzählung\n---\n#tag bleibt',
      createdAt: DateTime.utc(2026),
    );
    expect(renderObsidianBlock(Book(id: 1, title: 'X'), [h]).split('\n'), [
      obsidianBlockStart,
      '- "Erste Zeile',
      '  \\# keine Überschrift',
      '  \\- keine Liste" ${id(h)}',
      '\t- Gedanke',
      '\t  \\> kein Zitat',
      '\t  1\\. keine Aufzählung',
      '\t  \\---',
      '\t  #tag bleibt',
      obsidianBlockEnd,
    ]);
  });

  test('Buchnotiz steht vor den Highlights', () {
    final withNote = Book(id: 1, title: 'X', note: 'Großartig.');
    expect(renderObsidianBlock(withNote, [second]).split('\n').take(3),
        [obsidianBlockStart, 'Großartig.', '']);
  });

  test('Der Export hängt nicht von der App-Sprache ab: keine übersetzten Wörter', () {
    final text = renderNewObsidianFile(book, [first, second]);
    for (final word in ['Seite', 'S. ', 'Notiz', 'Página', 'Page ', 'Note:', 'Tags:']) {
      expect(text.contains(word), isFalse, reason: word);
    }
  });

  test('Neue Datei: Eigenschaften, dann der Block', () {
    expect(renderNewObsidianFile(book, [first]), '''
---
title: "Der Zauberberg"
author: "Thomas Mann"
year: 1924
isbn: "9783596294336"
tags:
  - Klassiker
  - lange-Bücher
readmem_id: 7
---

${renderObsidianBlock(book, [first])}
''');
  });

  test('Nur der Block wird ersetzt; eigener Text davor und danach bleibt', () {
    final existing = '---\ntitle: alt\nrating: 5\n---\nMeine Gedanken\n\n'
        '$obsidianBlockStart\n- "alt"\n$obsidianBlockEnd\n\nNachwort\n';
    final block = renderObsidianBlock(book, [first]);
    expect(replaceObsidianBlock(existing, block),
        '---\ntitle: alt\nrating: 5\n---\nMeine Gedanken\n\n$block\n\nNachwort\n');
  });

  test('Ein älterer Startmarker mit anderem Hinweistext wird erkannt', () {
    final existing = '%% readmem:start %%\n- "alt"\n%% readmem:end %%';
    expect(replaceObsidianBlock(existing, 'NEU'), 'NEU');
  });

  test('Ohne vollständige Marker fasst der Export die Datei nicht an', () {
    expect(replaceObsidianBlock('Nur eigener Text', 'NEU'), isNull);
    expect(replaceObsidianBlock('$obsidianBlockStart\n- "x"', 'NEU'), isNull);
    expect(hasObsidianBlock('$obsidianBlockStart\n$obsidianBlockEnd'), isTrue);
  });

  test('Dateiname: Autor – Titel, ohne verbotene Zeichen', () {
    expect(obsidianFileBaseName(book), 'Thomas Mann – Der Zauberberg');
    expect(obsidianFileBaseName(Book(id: 3, title: 'Was ist #1? [Teil 2/3]')),
        'Was ist 1 Teil 2 3');
    expect(obsidianFileBaseName(Book(id: 3, title: '...')), 'Book 3');
  });

  test('Tags werden zu gültigen Obsidian-Tags', () {
    expect(obsidianTag('#lange Bücher'), 'lange-Bücher');
    expect(obsidianTag('C++ & Co.'), 'C-Co');
    expect(obsidianTag('a/b_c'), 'a/b_c');
  });

  test('Block-ID bleibt gleich, wenn sich die Datenbank-ID ändert', () {
    final copy = Highlight(id: 99, bookId: 7, text: first.text, createdAt: first.createdAt);
    expect(obsidianBlockId(copy), obsidianBlockId(first));
    expect(obsidianBlockId(first), matches(RegExp(r'^\^rm-[0-9a-z]+$')));
  });
}

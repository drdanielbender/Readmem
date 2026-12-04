import 'package:flutter_test/flutter_test.dart';
import 'package:read_knowledge/data/models.dart';

Highlight at(DateTime when) => Highlight(bookId: 1, text: 'x', createdAt: when);

void main() {
  group('Lesezeitraum', () {
    final highlights = [
      at(DateTime(2026, 11, 3, 22, 15)),
      at(DateTime(2026, 10, 20, 8)),
      at(DateTime(2026, 11, 14, 7, 30)),
    ];

    test('Vorschlag: Tag des ersten und des letzten Highlights', () {
      final period = suggestedPeriod(highlights);
      expect(period.start, DateTime(2026, 10, 20));
      expect(period.end, DateTime(2026, 11, 14));
    });

    test('Ohne Highlights gibt es keinen Vorschlag', () {
      final period = suggestedPeriod(const []);
      expect(period.start, isNull);
      expect(period.end, isNull);
    });

    test('Manuelle Daten gehen vor, je Ende einzeln', () {
      final book = Book(title: 'T', startDate: DateTime(2026, 10, 1));
      final period = effectivePeriod(book, highlights);
      expect(period.start, DateTime(2026, 10, 1));
      expect(period.end, DateTime(2026, 11, 14));
    });
  });

  group('Tags', () {
    test('Raute und Leerraum werden entfernt', () {
      expect(addTag(const [], '  #Stoa '), ['Stoa']);
    });

    test('Doppelte Tags ohne Rücksicht auf Groß-/Kleinschreibung', () {
      const tags = ['Stoa'];
      expect(identical(addTag(tags, 'stoa'), tags), isTrue);
    });

    test('Leere Eingabe ändert nichts', () {
      const tags = ['a'];
      expect(identical(addTag(tags, ' # '), tags), isTrue);
    });
  });

  test('Highlight übersteht Speichern und Laden, mit und ohne Seite', () {
    final withPage = Highlight(bookId: 3, text: 'Zitat', page: 142, tags: ['a']);
    final loaded = Highlight.fromRow({...withPage.toRow(), 'id': 9});
    expect(loaded.page, 142);
    expect(loaded.text, 'Zitat');
    expect(loaded.tags, ['a']);

    final withoutPage = Highlight.fromRow({...Highlight(bookId: 3, text: 'x').toRow(), 'id': 10});
    expect(withoutPage.page, isNull);
    // Zeilen aus der Datenbank vor Version 2 haben die Spalte gar nicht.
    final legacyRow = {...withPage.toRow(), 'id': 11}..remove('page');
    expect(Highlight.fromRow(legacyRow).page, isNull);
  });

  test('Buch übersteht Speichern und Laden', () {
    final book = Book(
      title: 'Der Zauberberg',
      authors: 'Thomas Mann',
      source: BookSource.openLibrary,
      tags: ['Klassiker', 'Roman'],
      note: 'Notiz',
      startDate: DateTime(2026, 1, 2),
    );
    final loaded = Book.fromRow({...book.toRow(), 'id': 7});
    expect(loaded.id, 7);
    expect(loaded.title, book.title);
    expect(loaded.source, BookSource.openLibrary);
    expect(loaded.tags, book.tags);
    expect(loaded.startDate, book.startDate);
    expect(loaded.endDate, isNull);
  });

  group('Sortierschlüssel', () {
    test('Titel: ohne Akzente und ohne Zeichen am Anfang', () {
      expect(titleSortKey('„Ärger im Paradies“'), 'arger im paradies“');
      expect(titleSortKey('Über Menschen'), 'uber menschen');
    });

    test('Autor: Nachname des ersten Autors, dann Vornamen', () {
      expect(authorSortKey('Thomas Mann, Heinrich Mann'), 'mann thomas');
      expect(authorSortKey('Ödön von Horváth'), 'horvath odon von');
      expect(authorSortKey('Mann, Thomas'), 'mann');
      expect(authorSortKey(''), '');
      expect(authorSortKey('  '), '');
    });
  });
}

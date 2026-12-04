import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:read_knowledge/data/models.dart';
import 'package:read_knowledge/l10n/app_localizations.dart';
import 'package:read_knowledge/services/share_text.dart';

void main() {
  final de = lookupAppLocalizations(const Locale('de'));
  final en = lookupAppLocalizations(const Locale('en'));
  final es = lookupAppLocalizations(const Locale('es'));
  final book = Book(id: 1, title: 'Der Zauberberg', authors: 'Thomas Mann');
  final highlight = Highlight(
    bookId: 1,
    text: ' Die Zeit ist ein Geheimnis. ',
    page: 42,
    note: ' Dazu fällt mir etwas ein. ',
  );

  test('Nur der markierte Text: Zitat, Quelle, Vermerk', () {
    expect(
      highlightShareText(highlight: highlight, book: book, l10n: de, includeNote: false),
      '„Die Zeit ist ein Geheimnis.“\n'
      '— Thomas Mann, Der Zauberberg, S. 42\n'
      '\n'
      'via Readmem',
    );
  });

  test('Mit Notiz: die Notiz steht zwischen Quelle und Vermerk', () {
    expect(
      highlightShareText(highlight: highlight, book: book, l10n: de, includeNote: true),
      '„Die Zeit ist ein Geheimnis.“\n'
      '— Thomas Mann, Der Zauberberg, S. 42\n'
      '\n'
      'Dazu fällt mir etwas ein.\n'
      '\n'
      'via Readmem',
    );
  });

  test('Ohne Notiz, ohne Seite, ohne Autor bleibt nichts Leeres stehen', () {
    final plain = Highlight(bookId: 1, text: 'Quote.');
    expect(
      highlightShareText(
          highlight: plain, book: Book(title: 'Anonym'), l10n: en, includeNote: true),
      '“Quote.”\n— Anonym\n\nvia Readmem',
    );
  });

  test('Anführungszeichen und Seite folgen der Sprache', () {
    expect(
      highlightShareText(highlight: highlight, book: book, l10n: en, includeNote: false),
      startsWith('“Die Zeit ist ein Geheimnis.”\n— Thomas Mann, Der Zauberberg, p. 42'),
    );
    expect(
      highlightShareText(highlight: highlight, book: book, l10n: es, includeNote: false),
      '«Die Zeit ist ein Geheimnis.»\n'
      '— Thomas Mann, Der Zauberberg, pág. 42\n'
      '\n'
      'vía Readmem',
    );
  });
}

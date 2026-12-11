part of '../book_search.dart';

/// Baut aus der freien Eingabe eine Suchanfrage (CQL) für die DNB: Jedes Wort
/// muss irgendwo im Datensatz vorkommen, egal ob in Titel oder Autor. Eine ISBN
/// wird gezielt als Nummer gesucht. Null, wenn nichts Suchbares übrig bleibt.
String? dnbQuery(String query) {
  final isbn = _isbnOf(query);
  if (isbn != null) return 'num=$isbn';
  final words = _dnbWords(query);
  if (words.isEmpty) return null;
  // In Anführungszeichen, damit "und", "or", "not" als Wörter und nicht als
  // Verknüpfungen gelesen werden.
  return words.map((word) => 'WOE="$word"').join(' and ');
}

/// Dieselbe Eingabe als Wortfolge im Titel. Null bei einer ISBN oder leerer Eingabe.
String? dnbTitleQuery(String query) {
  if (_isbnOf(query) != null) return null;
  final words = _dnbWords(query);
  return words.isEmpty ? null : 'tit="${words.join(' ')}"';
}

/// Führt die beiden DNB-Antworten zusammen. Passt die Eingabe auf einen Autor
/// ("benedict wells"), stehen dessen Bücher vorn, sonst die Bücher, die die
/// Eingabe im Titel tragen. Ganz oben steht, was genau so heißt wie die Eingabe.
List<BookHit> rankDnb(
  String query, {
  required List<BookHit> titleHits,
  required List<BookHit> wordHits,
}) {
  final words = _dnbWords(query).map((word) => word.toLowerCase()).toList();
  final isAuthorSearch = words.isNotEmpty &&
      wordHits.any((hit) => words.every(hit.authors.toLowerCase().contains));
  final pool = isAuthorSearch ? mergeHits(wordHits, titleHits) : mergeHits(titleHits, wordHits);
  final wanted = _plain(query);
  return [
    ...pool.where((hit) => _plain(hit.title) == wanted),
    ...pool.where((hit) => _plain(hit.title) != wanted),
  ];
}

List<String> _dnbWords(String query) => [
      for (final raw in query.split(RegExp(r'\s+')))
        // Zeichen mit Sonderbedeutung in CQL entfernen, Satzzeichen am Rand kappen.
        raw
            .replaceAll(RegExp(r'["=<>()/\\*?]'), '')
            .replaceAll(RegExp(r"^[.,;:!'-]+|[.,;:!'-]+$"), ''),
    ].where((word) => word.isNotEmpty).take(12).toList();

/// Kleinschreibung ohne Satzzeichen, zum Vergleichen von Titeln.
String _plain(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

const _marcNamespace = 'http://www.loc.gov/MARC21/slim';

/// Sprachkürzel der App und ihr Gegenstück in den Katalogdaten (ISO 639-2/B).
const _marcLanguages = {'de': 'ger', 'en': 'eng', 'es': 'spa'};

/// Liest die Antwort der DNB (MARC21-XML). Hörbücher, Zeitschriften und anderes,
/// was kein Buch ist, entfällt. Ausgaben desselben Buchs werden zu einem
/// Treffer zusammengefasst, und Bücher in der Sprache [language] stehen vorn.
List<BookHit> parseDnb(String body, {required String language}) {
  final wanted = _marcLanguages[language];
  final books = <String, _DnbBook>{};
  final document = XmlDocument.parse(body);
  for (final record in document.findAllElements('record', namespaceUri: _marcNamespace)) {
    final marc = _MarcRecord(record);
    if (!marc.isBook) continue;
    final title = [
      marc.sub('245', 'a'),
      marc.sub('245', 'n'),
      marc.sub('245', 'p'),
    ].nonNulls.join(' – ');
    if (title.isEmpty) continue;
    final authors = marc.authors.take(3).join(', ');
    final edition = _DnbEdition(
      isbn: _preferIsbn13(marc.isbns),
      year: marc.year,
      printed: !marc.isElectronic,
      inWantedLanguage: wanted != null && marc.languages.contains(wanted),
    );
    books
        .putIfAbsent(
          '${title.toLowerCase()}|${authors.toLowerCase()}',
          () => _DnbBook(title, authors),
        )
        .add(edition);
  }
  // Dieselbe Ausgabe steht manchmal doppelt im Katalog, mit abweichenden
  // Angaben zu den Beteiligten; eine ISBN soll nur einmal erscheinen.
  final seenIsbns = <String>{};
  return [
    for (final book in books.values)
      if (book.inWantedLanguage) book.toHit(),
    for (final book in books.values)
      if (!book.inWantedLanguage) book.toHit(),
  ].where((hit) => hit.isbn == null || seenIsbns.add(hit.isbn!)).toList();
}

/// Ein Buch im DNB-Katalog mit allen gefundenen Ausgaben.
class _DnbBook {
  _DnbBook(this.title, this.authors);

  final String title;
  final String authors;
  bool inWantedLanguage = false;
  _DnbEdition? _best;
  int? _firstYear;

  void add(_DnbEdition edition) {
    inWantedLanguage |= edition.inWantedLanguage;
    if (_best == null || edition.rank < _best!.rank) _best = edition;
    final year = edition.year;
    if (year != null && (_firstYear == null || year < _firstYear!)) _firstYear = year;
  }

  BookHit toHit() {
    // Cover liefert die DNB nur zu einer ISBN-13.
    final isbn = _best?.isbn;
    final cover = isbn != null && isbn.length == 13
        ? 'https://portal.dnb.de/opac/mvb/cover?isbn=$isbn'
        : null;
    return BookHit(
      title: title,
      authors: authors,
      source: BookSource.dnb,
      coverUrl: cover,
      thumbUrl: cover == null ? null : '$cover&size=m',
      isbn: isbn,
      // Wie bei Open Library: das Jahr der frühesten Ausgabe.
      year: _firstYear,
    );
  }
}

class _DnbEdition {
  const _DnbEdition({
    required this.isbn,
    required this.year,
    required this.printed,
    required this.inWantedLanguage,
  });

  final String? isbn;
  final int? year;
  final bool printed;
  final bool inWantedLanguage;

  /// Kleiner ist besser: Ausgabe in der App-Sprache vor Übersetzung (viele
  /// Übersetzungen tragen denselben Titel), gedruckt vor E-Book, mit ISBN vor ohne.
  int get rank => (inWantedLanguage ? 0 : 4) + (printed ? 0 : 2) + (isbn != null ? 0 : 1);
}

/// Lesender Zugriff auf einen MARC21-Datensatz.
class _MarcRecord {
  _MarcRecord(XmlElement record) {
    for (final element in record.childElements) {
      switch (element.name.local) {
        case 'leader':
          _leader = element.innerText;
        case 'controlfield':
          _controls.add((element.getAttribute('tag') ?? '', element.innerText));
        case 'datafield':
          _fields.add(element);
      }
    }
  }

  String _leader = '';
  final _controls = <(String, String)>[];
  final _fields = <XmlElement>[];

  Iterable<XmlElement> fields(String tag) =>
      _fields.where((field) => field.getAttribute('tag') == tag);

  Iterable<String> control(String tag) =>
      _controls.where((c) => c.$1 == tag).map((c) => c.$2);

  static Iterable<String> subs(XmlElement field, String code) => field.childElements
      .where((sub) => sub.getAttribute('code') == code)
      .map((sub) => _marcText(sub.innerText))
      .where((text) => text.isNotEmpty);

  /// Erstes Unterfeld [code] im ersten Feld [tag], das eines hat.
  String? sub(String tag, String code) =>
      fields(tag).expand((field) => subs(field, code)).firstOrNull;

  /// Position 6 des Leaders ist die Art des Materials ("a" = Text, "i" =
  /// Hörbuch ...), Position 7 die Erscheinungsform ("m" = Einzelwerk).
  bool get isBook => _leader.length < 8 || (_leader[6] == 'a' && _leader[7] == 'm');

  bool get isElectronic =>
      control('007').any((value) => value.startsWith('c')) ||
      fields('338').any((field) => subs(field, 'b').contains('cr'));

  List<String> get isbns => [
        for (final field in fields('020'))
          for (final isbn in subs(field, 'a')) isbn.replaceAll(RegExp(r'[^0-9Xx]'), ''),
      ].where((isbn) => isbn.length == 10 || isbn.length == 13).toList();

  Set<String> get languages {
    final listed = {
      for (final field in fields('041')) ...subs(field, 'a'),
    };
    if (listed.isNotEmpty) return listed;
    final fixed = control('008').firstOrNull ?? '';
    return fixed.length >= 38 ? {fixed.substring(35, 38)} : const {};
  }

  int? get year {
    for (final tag in const ['264', '260']) {
      for (final field in fields(tag)) {
        for (final date in subs(field, 'c')) {
          final match = RegExp(r'\d{4}').firstMatch(date);
          if (match != null) return int.parse(match.group(0)!);
        }
      }
    }
    final fixed = control('008').firstOrNull ?? '';
    return fixed.length >= 11 ? int.tryParse(fixed.substring(7, 11)) : null;
  }

  /// Verfasser in der Schreibweise "Vorname Nachname". Hat ein Buch keine
  /// Verfasser (Sammelband), stehen hier die Herausgeber.
  List<String> get authors {
    List<String> withRole(String role, {required bool orNoRole}) => [
          for (final tag in const ['100', '700'])
            for (final field in fields(tag))
              if (subs(field, '4').contains(role) ||
                  (orNoRole && tag == '100' && subs(field, '4').isEmpty))
                ...subs(field, 'a').take(1).map(_invertName),
        ];

    final writers = withRole('aut', orNoRole: true);
    final names = writers.isNotEmpty ? writers : withRole('edt', orNoRole: false);
    if (names.isNotEmpty) return names.toSet().toList();
    // Manche Datensätze nennen die Beteiligten nur im Titelfeld:
    // "Jenny Erpenbeck ; suomentanut Jukka-Pekka Pajunen".
    final statement = sub('245', 'c')?.split(';').first.trim() ?? '';
    return statement.isEmpty ? const [] : [statement];
  }
}

/// Entfernt die unsichtbaren Markierungen, mit denen Kataloge Artikel am
/// Titelanfang kennzeichnen ("Die" in "Die Geschichten in uns").
String _marcText(String value) => value
    .replaceAll(RegExp('[\u0088\u0089\u0098\u009C]'), '')
    .replaceAllMapped(
      RegExp('[A-Za-z][\u0300-\u0327]'),
      (m) => _composed[m.group(0)] ?? m.group(0)!,
    )
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Zerlegte Zeichen ("U" + Trema), wie sie im DNB-Katalog stehen, und ihre
/// übliche Form ("Ü"). Sonst fände die Bibliothekssuche "Über" nicht.
const _composed = {
  'A\u0300': 'À',
  'A\u0301': 'Á',
  'A\u0302': 'Â',
  'A\u0303': 'Ã',
  'A\u0308': 'Ä',
  'E\u0300': 'È',
  'E\u0301': 'É',
  'E\u0302': 'Ê',
  'E\u0303': 'Ẽ',
  'E\u0308': 'Ë',
  'E\u0327': 'Ȩ',
  'I\u0300': 'Ì',
  'I\u0301': 'Í',
  'I\u0302': 'Î',
  'I\u0303': 'Ĩ',
  'I\u0308': 'Ï',
  'O\u0300': 'Ò',
  'O\u0301': 'Ó',
  'O\u0302': 'Ô',
  'O\u0303': 'Õ',
  'O\u0308': 'Ö',
  'U\u0300': 'Ù',
  'U\u0301': 'Ú',
  'U\u0302': 'Û',
  'U\u0303': 'Ũ',
  'U\u0308': 'Ü',
  'Y\u0300': 'Ỳ',
  'Y\u0301': 'Ý',
  'Y\u0302': 'Ŷ',
  'Y\u0303': 'Ỹ',
  'Y\u0308': 'Ÿ',
  'C\u0301': 'Ć',
  'C\u0302': 'Ĉ',
  'C\u0327': 'Ç',
  'N\u0300': 'Ǹ',
  'N\u0301': 'Ń',
  'N\u0303': 'Ñ',
  'N\u0327': 'Ņ',
  'a\u0300': 'à',
  'a\u0301': 'á',
  'a\u0302': 'â',
  'a\u0303': 'ã',
  'a\u0308': 'ä',
  'e\u0300': 'è',
  'e\u0301': 'é',
  'e\u0302': 'ê',
  'e\u0303': 'ẽ',
  'e\u0308': 'ë',
  'e\u0327': 'ȩ',
  'i\u0300': 'ì',
  'i\u0301': 'í',
  'i\u0302': 'î',
  'i\u0303': 'ĩ',
  'i\u0308': 'ï',
  'o\u0300': 'ò',
  'o\u0301': 'ó',
  'o\u0302': 'ô',
  'o\u0303': 'õ',
  'o\u0308': 'ö',
  'u\u0300': 'ù',
  'u\u0301': 'ú',
  'u\u0302': 'û',
  'u\u0303': 'ũ',
  'u\u0308': 'ü',
  'y\u0300': 'ỳ',
  'y\u0301': 'ý',
  'y\u0302': 'ŷ',
  'y\u0303': 'ỹ',
  'y\u0308': 'ÿ',
  'c\u0301': 'ć',
  'c\u0302': 'ĉ',
  'c\u0327': 'ç',
  'n\u0300': 'ǹ',
  'n\u0301': 'ń',
  'n\u0303': 'ñ',
  'n\u0327': 'ņ',
};

/// "Wells, Benedict" wird zu "Benedict Wells". Angehängte Lebensdaten und
/// überzählige Kommas ("Erpenbeck, Jenny,, 1967-") entfallen.
String _invertName(String name) {
  final parts = name
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty && !RegExp(r'^\d{3,4}\b').hasMatch(part))
      .toList();
  return switch (parts) {
    [final family, final given] => '$given $family',
    [final single] => single,
    _ => name,
  };
}

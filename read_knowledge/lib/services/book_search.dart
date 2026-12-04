import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../data/models.dart';

/// Ein Treffer der Buchsuche, noch nicht in der Bibliothek.
class BookHit {
  const BookHit({
    required this.title,
    required this.authors,
    required this.source,
    this.coverUrl,
    this.thumbUrl,
    this.isbn,
    this.year,
  });

  final String title;
  final String authors;
  final BookSource source;

  /// Großes Cover für die Bibliothek.
  final String? coverUrl;

  /// Kleines Cover für die Trefferliste.
  final String? thumbUrl;
  final String? isbn;
  final int? year;

  Book toBook() => Book(
        title: title,
        authors: authors,
        coverUrl: coverUrl,
        isbn: isbn,
        year: year,
        source: source,
      );
}

/// Buchsuche. Open Library und die Deutsche Nationalbibliothek werden bei
/// jeder Suche gleichzeitig gefragt; ihre Treffer erscheinen in einer Liste,
/// geordnet danach, wie gut sie zur Eingabe passen ([rankHits]).
///
/// Übertragen wird ausschließlich der Suchbegriff, nie Fotos oder Highlights.
class BookSearch {
  BookSearch({http.Client? client, Duration? grace})
      : _client = client ?? http.Client(),
        _grace = grace ?? const Duration(seconds: 3);

  final http.Client _client;

  /// So lange wird nach der ersten Antwort auf die langsamere Quelle gewartet.
  /// Kommt sie später, zählt nur die erste; die Liste springt nicht nachträglich um.
  final Duration _grace;

  static const _headers = {'User-Agent': 'ReadKnowledge/1.0 (book highlight app)'};
  static const _timeout = Duration(seconds: 12);
  static const _limit = 20;

  /// Die DNB führt jede Ausgabe einzeln (Taschenbuch, E-Book, Hörbuch ...).
  /// Deshalb werden mehr Datensätze geholt, als am Ende Treffer übrig bleiben.
  static const _dnbRecords = 40;

  /// Fragt Open Library und die DNB gleichzeitig und führt die Treffer
  /// zusammen. [language] (z. B. "de") bestimmt, in welcher Sprache Titel und
  /// Cover bevorzugt werden.
  ///
  /// Ein Fehler wird nur gemeldet, wenn keine Quelle geantwortet hat.
  Future<List<BookHit>> search(String query, {required String language}) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    final results = await _gather([
      searchOpenLibrary(q, language: language),
      searchDnb(q, language: language),
    ]);
    final answered = [for (final r in results) if (r.hits != null) r.hits!];
    if (answered.isEmpty) _rethrow(results);
    return rankHits(q, answered);
  }

  /// Wartet auf alle [requests], nach der ersten erfolgreichen Antwort aber
  /// höchstens [_grace] auf die übrigen. Eine Quelle, die nicht rechtzeitig
  /// antwortet, zählt wie eine ausgefallene.
  Future<List<({List<BookHit>? hits, Object? error})>> _gather(
    List<Future<List<BookHit>>> requests,
  ) async {
    final results = List<({List<BookHit>? hits, Object? error})>.filled(
      requests.length,
      (hits: null, error: TimeoutException('Keine Antwort', _grace)),
    );
    final done = Completer<void>();
    Timer? timer;
    var settled = 0;
    void finish() {
      timer?.cancel();
      if (!done.isCompleted) done.complete();
    }

    for (var i = 0; i < requests.length; i++) {
      requests[i].then(
        (hits) {
          if (done.isCompleted) return;
          results[i] = (hits: hits, error: null);
          if (++settled == requests.length) return finish();
          timer ??= Timer(_grace, finish);
        },
        onError: (Object error) {
          if (done.isCompleted) return;
          results[i] = (hits: null, error: error);
          if (++settled == requests.length) finish();
        },
      );
    }
    await done.future;
    return results;
  }

  static Never _rethrow(List<({List<BookHit>? hits, Object? error})> results) =>
      throw results.first.error!;

  static Future<({List<BookHit>? hits, Object? error})> _attempt(
    Future<List<BookHit>> request,
  ) async {
    try {
      return (hits: await request, error: null);
    } catch (error) {
      return (hits: null, error: error);
    }
  }

  Future<List<BookHit>> searchOpenLibrary(String query, {required String language}) async {
    final uri = Uri.https('openlibrary.org', '/search.json', {
      'q': query,
      'limit': '$_limit',
      'lang': language,
      'fields': 'title,author_name,first_publish_year,cover_i,isbn,'
          'editions,editions.title,editions.cover_i,editions.isbn',
    });
    return parseOpenLibrary(await _getJson(uri));
  }

  /// Katalog der Deutschen Nationalbibliothek (SRU-Schnittstelle, ohne
  /// Schlüssel und ohne Registrierung nutzbar).
  ///
  /// Die DNB sortiert nicht nach Relevanz, sondern nach Neuheit. Deshalb laufen
  /// zwei Anfragen gleichzeitig: eine nach allen Wörtern irgendwo im Datensatz
  /// und eine nach der Eingabe als Titel. [rankDnb] führt beide zusammen.
  Future<List<BookHit>> searchDnb(String query, {required String language}) async {
    final byWords = dnbQuery(query);
    if (byWords == null) return const [];
    final byTitle = dnbTitleQuery(query);
    Future<List<BookHit>> request(String cql) async {
      final uri = Uri.https('services.dnb.de', '/sru/dnb', {
        'version': '1.1',
        'operation': 'searchRetrieve',
        'query': cql,
        'recordSchema': 'MARC21-xml',
        'maximumRecords': '$_dnbRecords',
      });
      return parseDnb(await _getText(uri), language: language);
    }

    final results = await Future.wait([
      _attempt(request(byWords)),
      if (byTitle != null) _attempt(request(byTitle)),
    ]);
    if (results.every((r) => r.hits == null)) throw results.first.error!;
    final wordHits = results.first.hits ?? const [];
    final titleHits = results.length > 1 ? results.last.hits ?? const <BookHit>[] : const <BookHit>[];
    return rankDnb(query, titleHits: titleHits, wordHits: wordHits).take(_limit).toList();
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async =>
      jsonDecode(await _getText(uri)) as Map<String, dynamic>;

  Future<String> _getText(Uri uri) async {
    final response = await _client.get(uri, headers: _headers).timeout(_timeout);
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return utf8.decode(response.bodyBytes);
  }

  void close() => _client.close();
}

List<BookHit> parseOpenLibrary(Map<String, dynamic> json) {
  final hits = <BookHit>[];
  for (final doc in _maps(json['docs'])) {
    // Mit dem Parameter "lang" liefert Open Library unter "editions" die Ausgabe
    // in der gewünschten Sprache; deren Titel und Cover gehen vor.
    final editionDocs = doc['editions'] is Map ? _maps((doc['editions'] as Map)['docs']) : null;
    final edition = editionDocs == null || editionDocs.isEmpty ? null : editionDocs.first;
    final title = _text(edition?['title']) ?? _text(doc['title']);
    if (title == null) continue;
    final coverId = edition?['cover_i'] ?? doc['cover_i'];
    hits.add(BookHit(
      title: title,
      authors: _strings(doc['author_name']).take(3).join(', '),
      source: BookSource.openLibrary,
      coverUrl: coverId is int ? 'https://covers.openlibrary.org/b/id/$coverId-L.jpg' : null,
      thumbUrl: coverId is int ? 'https://covers.openlibrary.org/b/id/$coverId-M.jpg' : null,
      isbn: _preferIsbn13(_strings(edition?['isbn'])) ?? _preferIsbn13(_strings(doc['isbn'])),
      year: doc['first_publish_year'] is int ? doc['first_publish_year'] as int : null,
    ));
  }
  return hits;
}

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

/// Die ISBN aus einem gescannten Barcode, sonst null. Bücher tragen die ISBN
/// als EAN-13 mit dem Präfix 978 oder 979 ("Bookland"); andere EAN-Codes (etwa
/// der Preis-Zusatz oder Codes von Zeitschriften) und Lesefehler mit falscher
/// Prüfziffer werden verworfen.
String? isbnFromBarcode(String? raw) {
  if (raw == null) return null;
  final digits = raw.trim();
  if (!RegExp(r'^97[89]\d{10}$').hasMatch(digits)) return null;
  var sum = 0;
  for (var i = 0; i < 13; i++) {
    sum += int.parse(digits[i]) * (i.isEven ? 1 : 3);
  }
  return sum % 10 == 0 ? digits : null;
}

String? _isbnOf(String query) {
  final digits = query.replaceAll(RegExp(r'[\s-]'), '');
  return _isbnPattern.hasMatch(digits) ? digits.toUpperCase() : null;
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

final _isbnPattern = RegExp(r'^(\d{9}[\dXx]|\d{13})$');

/// Nimmt Treffer aus [extra] hinzu, die in [base] noch fehlen (gleiche ISBN oder
/// gleicher Titel und Autor gelten als dasselbe Buch).
List<BookHit> mergeHits(List<BookHit> base, List<BookHit> extra) {
  final seenKeys = {for (final h in base) _bookKey(h)};
  final seenIsbns = {for (final h in base) if (h.isbn != null) h.isbn!};
  return [
    ...base,
    for (final h in extra)
      if (!seenKeys.contains(_bookKey(h)) && !(h.isbn != null && seenIsbns.contains(h.isbn))) h,
  ];
}

/// Führt die Treffer mehrerer Quellen zu einer Liste zusammen.
///
/// 1. Die Listen werden reißverschlussartig gemischt (erster Treffer jeder
///    Quelle, dann der zweite ...), damit bei Gleichstand keine Quelle bevorzugt ist.
/// 2. Dasselbe Buch aus mehreren Quellen erscheint einmal; fehlende Angaben
///    (Cover, ISBN, Jahr) werden aus den Doppeln ergänzt.
/// 3. Sortiert wird nach [matchScore]. Bei einer ISBN-Suche bleibt die Reihenfolge,
///    weil jede Quelle dann ohnehin nur das passende Buch liefert.
List<BookHit> rankHits(String query, List<List<BookHit>> sources) {
  final interleaved = <BookHit>[
    for (var i = 0; sources.any((list) => i < list.length); i++)
      for (final list in sources)
        if (i < list.length) list[i],
  ];

  final groups = <List<BookHit>>[];
  final byKey = <String, List<BookHit>>{};
  final byIsbn = <String, List<BookHit>>{};
  for (final hit in interleaved) {
    final group = byKey[_bookKey(hit)] ?? (hit.isbn == null ? null : byIsbn[hit.isbn]);
    if (group != null) {
      group.add(hit);
    } else {
      groups.add([hit]);
    }
    final current = group ?? groups.last;
    byKey[_bookKey(hit)] = current;
    if (hit.isbn != null) byIsbn[hit.isbn!] = current;
  }
  final merged = [for (final group in groups) _combine(group)];
  if (_isbnOf(query) != null) return merged;

  final scores = {for (final hit in merged) hit: matchScore(query, hit)};
  // Stabil sortieren: bei gleicher Punktzahl gilt die gemischte Reihenfolge.
  final indexed = merged.indexed.toList()
    ..sort((a, b) {
      final byScore = scores[b.$2]!.compareTo(scores[a.$2]!);
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });
  return [for (final (_, hit) in indexed) hit];
}

/// Wie gut ein Treffer zur Eingabe passt; höher ist besser.
///
/// - Bis 100 Punkte dafür, wie viele der eingegebenen Wörter in Titel oder
///   Autor vorkommen. Das drängt Teiltreffer nach unten.
/// - Bis 40 Punkte dafür, wie viel des Titels die Eingabe abdeckt. Ein Buch
///   *über* einen Roman hat einen längeren Titel als der Roman selbst.
/// - 30 Punkte, wenn die Wörter, die nicht im Titel stehen, den Autor nennen.
/// - 20 Punkte, wenn der Titel genau der Eingabe entspricht.
/// - Je 2 Punkte für Cover und ISBN, als Entscheidung bei Gleichstand.
double matchScore(String query, BookHit hit) {
  final words = _words(query);
  if (words.isEmpty) return 0;
  final title = _words(hit.title);
  final authors = _words(hit.authors);

  bool matches(String word, List<String> tokens) => tokens.any((token) =>
      token == word || (word.length >= 3 && token.startsWith(word)));

  final inTitle = words.where((word) => matches(word, title)).toList();
  final inAuthors = words.where((word) => matches(word, authors)).toList();
  final found = words.where((word) => inTitle.contains(word) || inAuthors.contains(word));

  var score = 100 * found.length / words.length;
  if (title.isNotEmpty && inTitle.isNotEmpty) {
    final covered = title.where((token) => words.any((word) => matches(word, [token])));
    score += 40 * covered.length / title.length;
  }
  final rest = words.where((word) => !inTitle.contains(word)).toList();
  if (rest.isNotEmpty && rest.every(inAuthors.contains)) score += 30;
  if (title.isNotEmpty && title.join(' ') == words.join(' ')) score += 20;
  if (hit.coverUrl != null) score += 2;
  if (hit.isbn != null) score += 2;
  return score;
}

/// Erster Treffer einer Gruppe, ergänzt um Angaben der übrigen.
BookHit _combine(List<BookHit> group) {
  final first = group.first;
  if (group.length == 1) return first;
  final withCover = group.where((h) => h.coverUrl != null).firstOrNull;
  return BookHit(
    title: first.title,
    authors: first.authors.isNotEmpty
        ? first.authors
        : group.map((h) => h.authors).firstWhere((a) => a.isNotEmpty, orElse: () => ''),
    source: first.source,
    coverUrl: first.coverUrl ?? withCover?.coverUrl,
    thumbUrl: first.coverUrl != null ? first.thumbUrl : withCover?.thumbUrl,
    isbn: first.isbn ?? group.map((h) => h.isbn).nonNulls.firstOrNull,
    year: first.year ?? group.map((h) => h.year).nonNulls.firstOrNull,
  );
}

/// Schlüssel für "dasselbe Buch": Titel und Nachname des ersten Autors, ohne
/// Groß-/Kleinschreibung, Akzente und Satzzeichen.
String _bookKey(BookHit hit) {
  final firstAuthor = _words(hit.authors.split(',').first, keepLetters: true);
  return '${_words(hit.title, keepLetters: true).join(' ')}|'
      '${firstAuthor.isEmpty ? '' : firstAuthor.last}';
}

/// Wörter zum Vergleichen: klein, ohne Akzente ("Über" = "uber"), ohne
/// Satzzeichen und ohne einzelne Buchstaben (das "s" aus "Handmaid's"). Für
/// den Buch-Schlüssel bleiben einzelne Buchstaben ([keepLetters]), damit
/// "Band A" und "Band B" verschiedene Bücher bleiben.
List<String> _words(String value, {bool keepLetters = false}) {
  return foldAccents(value)
      .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
      .where((word) => word.isNotEmpty && (keepLetters || word.length > 1 || RegExp(r'\d').hasMatch(word)))
      .toList();
}

List<Map<String, dynamic>> _maps(Object? value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : const [];

List<String> _strings(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];

String? _text(Object? value) => value is String && value.trim().isNotEmpty ? value.trim() : null;

String? _preferIsbn13(List<String> isbns) {
  if (isbns.isEmpty) return null;
  return isbns.firstWhere((i) => i.length == 13, orElse: () => isbns.first);
}

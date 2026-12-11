import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../data/models.dart';

part 'book_search/dnb.dart';
part 'book_search/open_library.dart';
part 'book_search/ranking.dart';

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

  static const _headers = {'User-Agent': 'Readmem/1.0 (book highlight app)'};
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

final _isbnPattern = RegExp(r'^(\d{9}[\dXx]|\d{13})$');

String? _isbnOf(String query) {
  final digits = query.replaceAll(RegExp(r'[\s-]'), '');
  return _isbnPattern.hasMatch(digits) ? digits.toUpperCase() : null;
}

String? _preferIsbn13(List<String> isbns) {
  if (isbns.isEmpty) return null;
  return isbns.firstWhere((i) => i.length == 13, orElse: () => isbns.first);
}

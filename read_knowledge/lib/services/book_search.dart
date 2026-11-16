import 'dart:convert';

import 'package:http/http.dart' as http;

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

/// Buchsuche. Open Library ist die erste Quelle; Google Books ergänzt nur, wenn
/// Open Library nichts liefert oder der Nutzer ausdrücklich dort weitersucht.
///
/// Übertragen wird ausschließlich der Suchbegriff, nie Fotos oder Highlights.
class BookSearch {
  BookSearch({http.Client? client, String? googleApiKey})
      : _client = client ?? http.Client(),
        _googleApiKey = googleApiKey ?? const String.fromEnvironment('GOOGLE_BOOKS_API_KEY');

  final http.Client _client;
  final String _googleApiKey;

  static const _headers = {'User-Agent': 'ReadKnowledge/1.0 (book highlight app)'};
  static const _timeout = Duration(seconds: 12);
  static const _limit = 20;

  /// Google Books beantwortet Anfragen ohne API-Schlüssel nicht mehr
  /// (Tageskontingent 0). Ohne Schlüssel wird Google deshalb nie angefragt.
  bool get googleAvailable => _googleApiKey.isNotEmpty;

  /// Sucht in Open Library und weicht bei null Treffern oder einem Fehler auf
  /// Google Books aus, sofern verfügbar. [language] (z. B. "de") bestimmt, in
  /// welcher Sprache Open Library Titel und Cover bevorzugt.
  Future<List<BookHit>> search(String query, {required String language}) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    try {
      final hits = await searchOpenLibrary(q, language: language);
      if (hits.isNotEmpty || !googleAvailable) return hits;
    } catch (_) {
      if (!googleAvailable) rethrow;
    }
    return searchGoogle(q, language: language);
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

  Future<List<BookHit>> searchGoogle(String query, {required String language}) async {
    if (!googleAvailable) return const [];
    final digits = query.replaceAll(RegExp(r'[\s-]'), '');
    final isIsbn = RegExp(r'^(\d{9}[\dXx]|\d{13})$').hasMatch(digits);
    final uri = Uri.https('www.googleapis.com', '/books/v1/volumes', {
      'q': isIsbn ? 'isbn:$digits' : query,
      'maxResults': '$_limit',
      'printType': 'books',
      'hl': language,
      'key': _googleApiKey,
    });
    return parseGoogleBooks(await _getJson(uri));
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final response = await _client.get(uri, headers: _headers).timeout(_timeout);
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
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

List<BookHit> parseGoogleBooks(Map<String, dynamic> json) {
  final hits = <BookHit>[];
  for (final item in _maps(json['items'])) {
    final info = item['volumeInfo'];
    if (info is! Map) continue;
    final title = _text(info['title']);
    if (title == null) continue;
    final subtitle = _text(info['subtitle']);
    final images = info['imageLinks'];
    String? image(String key) {
      final url = images is Map ? _text(images[key]) : null;
      // Google liefert http-Adressen; die App lädt nur über https.
      return url?.replaceFirst('http://', 'https://');
    }

    final identifiers = [
      for (final id in _maps(info['industryIdentifiers']))
        if (_text(id['identifier']) != null) _text(id['identifier'])!,
    ];
    final published = _text(info['publishedDate']);
    hits.add(BookHit(
      title: subtitle == null ? title : '$title: $subtitle',
      authors: _strings(info['authors']).take(3).join(', '),
      source: BookSource.googleBooks,
      coverUrl: image('thumbnail') ?? image('smallThumbnail'),
      thumbUrl: image('smallThumbnail') ?? image('thumbnail'),
      isbn: _preferIsbn13(identifiers),
      year: published == null || published.length < 4
          ? null
          : int.tryParse(published.substring(0, 4)),
    ));
  }
  return hits;
}

/// Nimmt Treffer aus [extra] hinzu, die in [base] noch fehlen (gleiche ISBN oder
/// gleicher Titel und Autor gelten als dasselbe Buch).
List<BookHit> mergeHits(List<BookHit> base, List<BookHit> extra) {
  String key(BookHit h) => '${h.title.toLowerCase()}|${h.authors.toLowerCase()}';
  final seenKeys = {for (final h in base) key(h)};
  final seenIsbns = {for (final h in base) if (h.isbn != null) h.isbn!};
  return [
    ...base,
    for (final h in extra)
      if (!seenKeys.contains(key(h)) && !(h.isbn != null && seenIsbns.contains(h.isbn))) h,
  ];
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

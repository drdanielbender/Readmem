part of '../book_search.dart';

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

List<Map<String, dynamic>> _maps(Object? value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : const [];

List<String> _strings(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];

String? _text(Object? value) => value is String && value.trim().isNotEmpty ? value.trim() : null;

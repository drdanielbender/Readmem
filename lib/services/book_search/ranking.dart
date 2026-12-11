part of '../book_search.dart';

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

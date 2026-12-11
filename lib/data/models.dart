import 'dart:convert';

/// Schneidet die Uhrzeit ab; Lesedaten sind reine Kalendertage.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Woher die Metadaten eines Buchs stammen. Bücher, die früher über Google
/// Books kamen, werden beim Laden als [manual] gelesen.
enum BookSource { openLibrary, dnb, manual }

class Book {
  Book({
    this.id,
    required this.title,
    this.authors = '',
    this.coverUrl,
    this.isbn,
    this.year,
    this.source = BookSource.manual,
    this.note = '',
    List<String>? tags,
    this.startDate,
    this.endDate,
    DateTime? addedAt,
  })  : tags = tags ?? [],
        addedAt = addedAt ?? DateTime.now();

  int? id;
  String title;
  String authors;

  /// http(s)-Adresse oder Bilddatei der App, relativ zu `appDocumentsPath`
  /// ("covers/cover_1.jpg").
  String? coverUrl;
  String? isbn;
  int? year;
  BookSource source;

  /// Allgemeine Notiz zum Buch.
  String note;
  List<String> tags;

  /// Vom Nutzer gesetzte Lesedaten. Null bedeutet: aus den Highlights ableiten.
  DateTime? startDate;
  DateTime? endDate;
  DateTime addedAt;

  Map<String, Object?> toRow() => {
        'title': title,
        'authors': authors,
        'cover_url': coverUrl,
        'isbn': isbn,
        'year': year,
        'source': source.name,
        'note': note,
        'tags': jsonEncode(tags),
        'start_date': startDate?.millisecondsSinceEpoch,
        'end_date': endDate?.millisecondsSinceEpoch,
        'added_at': addedAt.millisecondsSinceEpoch,
      };

  factory Book.fromRow(Map<String, Object?> row) => Book(
        id: row['id'] as int,
        title: row['title'] as String,
        authors: row['authors'] as String? ?? '',
        coverUrl: row['cover_url'] as String?,
        isbn: row['isbn'] as String?,
        year: row['year'] as int?,
        source: BookSource.values.asNameMap()[row['source']] ?? BookSource.manual,
        note: row['note'] as String? ?? '',
        tags: _decodeTags(row['tags']),
        startDate: _decodeDate(row['start_date']),
        endDate: _decodeDate(row['end_date']),
        addedAt: _decodeDate(row['added_at']),
      );
}

class Highlight {
  Highlight({
    this.id,
    required this.bookId,
    required this.text,
    this.page,
    this.note = '',
    List<String>? tags,
    DateTime? createdAt,
  })  : tags = tags ?? [],
        createdAt = createdAt ?? DateTime.now();

  int? id;
  final int bookId;
  String text;

  /// Seitenzahl im Buch; freiwillige Angabe.
  int? page;
  String note;
  List<String> tags;
  DateTime createdAt;

  Map<String, Object?> toRow() => {
        'book_id': bookId,
        'text': text,
        'page': page,
        'note': note,
        'tags': jsonEncode(tags),
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory Highlight.fromRow(Map<String, Object?> row) => Highlight(
        id: row['id'] as int,
        bookId: row['book_id'] as int,
        text: row['text'] as String,
        page: row['page'] as int?,
        note: row['note'] as String? ?? '',
        tags: _decodeTags(row['tags']),
        createdAt: _decodeDate(row['created_at']),
      );
}

/// Zeitraum eines Buchs; beide Enden können fehlen.
typedef ReadingPeriod = ({DateTime? start, DateTime? end});

/// Lesezeitraum, wie er aus dem ersten und letzten Highlight folgt.
ReadingPeriod suggestedPeriod(Iterable<Highlight> highlights) {
  DateTime? first;
  DateTime? last;
  for (final h in highlights) {
    if (first == null || h.createdAt.isBefore(first)) first = h.createdAt;
    if (last == null || h.createdAt.isAfter(last)) last = h.createdAt;
  }
  return (
    start: first == null ? null : dateOnly(first),
    end: last == null ? null : dateOnly(last),
  );
}

/// Wirksamer Lesezeitraum: manuell gesetzte Daten gehen vor, sonst der Vorschlag.
ReadingPeriod effectivePeriod(Book book, Iterable<Highlight> highlights) {
  final suggested = suggestedPeriod(highlights);
  return (
    start: book.startDate == null ? suggested.start : dateOnly(book.startDate!),
    end: book.endDate == null ? suggested.end : dateOnly(book.endDate!),
  );
}

/// Bringt eine Tag-Eingabe in Form: ohne führendes #, ohne Leerraum am Rand.
String normalizeTag(String raw) => raw.trim().replaceFirst(RegExp(r'^#+\s*'), '');

/// Fügt [raw] zu [tags] hinzu, wenn es (ohne Rücksicht auf Groß-/Kleinschreibung)
/// noch nicht enthalten ist. Gibt die neue Liste zurück.
List<String> addTag(List<String> tags, String raw) {
  final tag = normalizeTag(raw);
  if (tag.isEmpty) return tags;
  if (tags.any((t) => t.toLowerCase() == tag.toLowerCase())) return tags;
  return [...tags, tag];
}

/// Klein geschrieben und ohne Akzente ("Über" → "uber", "ß" → "ss"), zum
/// Vergleichen und Sortieren. Kataloge schreiben Umlaute teils zerlegt ("U" +
/// Trema): die Zeichen für Akzente entfallen, übrig bleibt der Grundbuchstabe.
String foldAccents(String value) {
  final plain = value.toLowerCase().replaceAll(RegExp(r'\p{M}', unicode: true), '');
  final folded = StringBuffer();
  for (final rune in plain.runes) {
    final char = String.fromCharCode(rune);
    folded.write(_folds[char] ?? char);
  }
  return folded.toString();
}

/// Sortierschlüssel für einen Titel: ohne Akzente und ohne Anführungszeichen
/// oder andere Zeichen am Anfang ("„Ärger“" steht bei A).
String titleSortKey(String title) =>
    foldAccents(title).replaceFirst(RegExp(r'^[^\p{L}\p{N}]+', unicode: true), '');

/// Sortierschlüssel für die Autoren: der Nachname des ersten Autors, dann die
/// Vornamen. "Thomas Mann, Heinrich Mann" → "mann thomas". Steht der Name schon
/// in der Form "Mann, Thomas", ist das erste Stück vor dem Komma der Nachname.
/// Leer, wenn es keinen Autor gibt.
String authorSortKey(String authors) {
  final first = authors.split(RegExp(r'[,;&]')).first.trim();
  final words = first.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '';
  final surname = words.removeLast();
  return titleSortKey([surname, ...words].join(' '));
}

const _folds = {
  'ä': 'a', 'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'å': 'a',
  'ö': 'o', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ø': 'o',
  'ü': 'u', 'ù': 'u', 'ú': 'u', 'û': 'u',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ñ': 'n', 'ç': 'c', 'ß': 'ss',
  '\u2019': "'", '\u2018': "'",
};

List<String> _decodeTags(Object? raw) {
  if (raw is! String || raw.isEmpty) return [];
  try {
    return (jsonDecode(raw) as List).whereType<String>().toList();
  } on FormatException {
    return [];
  }
}

DateTime? _decodeDate(Object? ms) =>
    ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null;

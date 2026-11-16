import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Bücher und Highlights: im Speicher für die Oberfläche, jede Änderung sofort
/// in SQLite.
class LibraryStore extends ChangeNotifier {
  LibraryStore(this._db);
  final Database _db;

  final List<Book> _books = [];
  final Map<int, List<Highlight>> _highlights = {};

  Future<void> load() async {
    _books
      ..clear()
      ..addAll((await _db.query('books')).map(Book.fromRow));
    _highlights.clear();
    final rows = await _db.query('highlights', orderBy: 'created_at DESC, id DESC');
    for (final h in rows.map(Highlight.fromRow)) {
      _highlights.putIfAbsent(h.bookId, () => []).add(h);
    }
    notifyListeners();
  }

  /// Bücher, zuletzt benutzte zuerst (neuestes Highlight, sonst Anlagedatum).
  List<Book> get books {
    final sorted = [..._books];
    sorted.sort((a, b) => lastActivity(b).compareTo(lastActivity(a)));
    return sorted;
  }

  bool get isEmpty => _books.isEmpty;

  Book? bookById(int id) {
    for (final b in _books) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// Ein schon vorhandenes Buch mit gleichem Titel und Autor, falls es eines gibt.
  Book? findDuplicate(String title, String authors) {
    final t = title.trim().toLowerCase();
    final a = authors.trim().toLowerCase();
    for (final b in _books) {
      if (b.title.trim().toLowerCase() == t && b.authors.trim().toLowerCase() == a) {
        return b;
      }
    }
    return null;
  }

  /// Highlights eines Buchs, neueste zuerst.
  List<Highlight> highlightsOf(int bookId) => _highlights[bookId] ?? const [];

  DateTime lastActivity(Book book) {
    final list = highlightsOf(book.id!);
    if (list.isEmpty) return book.addedAt;
    final newest = list.first.createdAt;
    return newest.isAfter(book.addedAt) ? newest : book.addedAt;
  }

  ReadingPeriod suggestedPeriodOf(Book book) => suggestedPeriod(highlightsOf(book.id!));

  ReadingPeriod periodOf(Book book) => effectivePeriod(book, highlightsOf(book.id!));

  /// Alle bisher vergebenen Tags (Bücher und Highlights), alphabetisch.
  List<String> get allTags {
    final byKey = <String, String>{};
    void collect(Iterable<String> tags) {
      for (final t in tags) {
        byKey.putIfAbsent(t.toLowerCase(), () => t);
      }
    }

    for (final b in _books) {
      collect(b.tags);
    }
    for (final list in _highlights.values) {
      for (final h in list) {
        collect(h.tags);
      }
    }
    return byKey.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  Future<Book> addBook(Book book) async {
    book.id = await _db.insert('books', book.toRow());
    _books.add(book);
    notifyListeners();
    return book;
  }

  /// Speichert geänderte Felder eines Buchs.
  Future<void> updateBook(Book book) async {
    await _db.update('books', book.toRow(), where: 'id = ?', whereArgs: [book.id]);
    notifyListeners();
  }

  Future<void> deleteBook(Book book) async {
    // Die Highlights löscht die Datenbank mit (ON DELETE CASCADE).
    await _db.delete('books', where: 'id = ?', whereArgs: [book.id]);
    _books.removeWhere((b) => b.id == book.id);
    _highlights.remove(book.id);
    notifyListeners();
  }

  /// Legt ein Highlight an oder speichert ein geändertes.
  Future<void> saveHighlight(Highlight highlight) async {
    if (highlight.id == null) {
      highlight.id = await _db.insert('highlights', highlight.toRow());
      _highlights.putIfAbsent(highlight.bookId, () => []).insert(0, highlight);
    } else {
      await _db.update('highlights', highlight.toRow(),
          where: 'id = ?', whereArgs: [highlight.id]);
    }
    notifyListeners();
  }

  Future<void> deleteHighlight(Highlight highlight) async {
    await _db.delete('highlights', where: 'id = ?', whereArgs: [highlight.id]);
    _highlights[highlight.bookId]?.removeWhere((h) => h.id == highlight.id);
    notifyListeners();
  }
}

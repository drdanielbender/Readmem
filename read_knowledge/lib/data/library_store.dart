import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Reihenfolgen, in denen die Bibliothek ihre Bücher zeigen kann.
enum LibrarySort {
  /// Zuletzt benutzte zuerst (neuestes Highlight, sonst Anlagedatum).
  recent,

  /// Zuletzt hinzugefügte zuerst.
  added,

  /// Titel von A bis Z.
  title,

  /// Nachname des ersten Autors von A bis Z; Bücher ohne Autor am Ende.
  author,

  /// Bücher mit den meisten Highlights zuerst.
  highlights,
}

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
    final rows = await _db.query(
      'highlights',
      orderBy: 'created_at DESC, id DESC',
    );
    for (final h in rows.map(Highlight.fromRow)) {
      _highlights.putIfAbsent(h.bookId, () => []).add(h);
    }
    notifyListeners();
  }

  /// Bücher, zuletzt benutzte zuerst (neuestes Highlight, sonst Anlagedatum).
  List<Book> get books => sortedBooks(LibrarySort.recent);

  /// Bücher in der gewählten Reihenfolge. Bei Gleichstand stehen zuletzt
  /// benutzte Bücher vorn, damit die Reihenfolge immer feststeht.
  List<Book> sortedBooks(LibrarySort sort) {
    int recent(Book a, Book b) => lastActivity(b).compareTo(lastActivity(a));
    int byTitle(Book a, Book b) => titleSortKey(a.title).compareTo(titleSortKey(b.title));
    int byAuthor(Book a, Book b) {
      final ka = authorSortKey(a.authors);
      final kb = authorSortKey(b.authors);
      if (ka.isEmpty != kb.isEmpty) return ka.isEmpty ? 1 : -1;
      return ka.compareTo(kb);
    }

    final List<int Function(Book, Book)> order = switch (sort) {
      LibrarySort.recent => [recent],
      LibrarySort.added => [(a, b) => b.addedAt.compareTo(a.addedAt)],
      LibrarySort.title => [byTitle, byAuthor],
      LibrarySort.author => [byAuthor, byTitle],
      LibrarySort.highlights => [
          (a, b) => highlightsOf(b.id!).length.compareTo(highlightsOf(a.id!).length),
        ],
    };
    return [..._books]..sort((a, b) {
        for (final compare in [...order, recent]) {
          final result = compare(a, b);
          if (result != 0) return result;
        }
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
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
    await _db.update(
      'books',
      book.toRow(),
      where: 'id = ?',
      whereArgs: [book.id],
    );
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

  /// Ersetzt die ganze Bibliothek, etwa beim Wiederherstellen einer Sicherung.
  /// Die Bücher behalten ihre IDs, damit die Highlights auf sie zeigen. Alles
  /// geschieht in einer Transaktion: Scheitert ein Schritt, bleibt die alte
  /// Bibliothek unverändert.
  Future<void> replaceAll(List<Book> books, List<Highlight> highlights) async {
    await _db.transaction((txn) async {
      await txn.delete('highlights');
      await txn.delete('books');
      for (final book in books) {
        await txn.insert('books', {...book.toRow(), 'id': book.id});
      }
      for (final highlight in highlights) {
        await txn.insert('highlights', highlight.toRow());
      }
    });
    await load();
  }
}

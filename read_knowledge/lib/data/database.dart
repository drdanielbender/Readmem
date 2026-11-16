import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Öffnet die lokale SQLite-Datenbank. Alle Daten bleiben auf dem Gerät.
Future<Database> openAppDatabase() async {
  return openDatabase(
    p.join(await getDatabasesPath(), 'read_knowledge.db'),
    version: 2,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onUpgrade: (db, oldVersion, newVersion) async {
      // Version 2: freiwillige Seitenzahl am Highlight.
      if (oldVersion < 2) await db.execute('ALTER TABLE highlights ADD COLUMN page INTEGER');
    },
    onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE books(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          authors TEXT NOT NULL DEFAULT '',
          cover_url TEXT,
          isbn TEXT,
          year INTEGER,
          source TEXT NOT NULL DEFAULT 'manual',
          note TEXT NOT NULL DEFAULT '',
          tags TEXT NOT NULL DEFAULT '[]',
          start_date INTEGER,
          end_date INTEGER,
          added_at INTEGER NOT NULL
        )''');
      await db.execute('''
        CREATE TABLE highlights(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          book_id INTEGER NOT NULL REFERENCES books(id) ON DELETE CASCADE,
          text TEXT NOT NULL,
          page INTEGER,
          note TEXT NOT NULL DEFAULT '',
          tags TEXT NOT NULL DEFAULT '[]',
          created_at INTEGER NOT NULL
        )''');
      await db.execute(
          'CREATE INDEX idx_highlights_book ON highlights(book_id)');
    },
  );
}

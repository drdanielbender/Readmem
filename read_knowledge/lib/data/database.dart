import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'app_files.dart';

/// Öffnet die lokale SQLite-Datenbank. Alle Daten bleiben auf dem Gerät.
Future<Database> openAppDatabase() async {
  return openDatabase(
    p.join(await getDatabasesPath(), 'read_knowledge.db'),
    version: 3,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onUpgrade: (db, oldVersion, newVersion) async {
      // Version 2: freiwillige Seitenzahl am Highlight.
      if (oldVersion < 2) await db.execute('ALTER TABLE highlights ADD COLUMN page INTEGER');
      // Version 3: eigene Coverfotos relativ zum App-Ordner statt mit absolutem
      // Pfad, damit sie Updates und das Wiederherstellen überstehen.
      if (oldVersion < 3) await migrateCoverPaths(db);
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

/// Schreibt absolute Coverpfade in die relative Form um (siehe [relativeCoverPath]).
Future<void> migrateCoverPaths(DatabaseExecutor db) async {
  final rows = await db.query('books', columns: ['id', 'cover_url'], where: 'cover_url IS NOT NULL');
  for (final row in rows) {
    final relative = relativeCoverPath(row['cover_url'] as String);
    if (relative == null) continue;
    await db.update('books', {'cover_url': relative}, where: 'id = ?', whereArgs: [row['id']]);
  }
}

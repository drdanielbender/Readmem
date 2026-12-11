// Testhilfen: Datenbank und Passwortspeicher im Speicher.
import 'package:flutter_test/flutter_test.dart';
import 'package:read_knowledge/services/backup_service.dart';
import 'package:read_knowledge/services/vault_folder.dart';
import 'package:sqflite/sqflite.dart';

/// Hält Zeilen im Speicher; versteht genau die Aufrufe, die [LibraryStore] macht.
class FakeDatabase implements Database {
  final tables = <String, List<Map<String, Object?>>>{'books': [], 'highlights': []};
  int _nextId = 1;

  @override
  Future<int> insert(String table, Map<String, Object?> values,
      {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) async {
    // Eine mitgegebene ID gilt (Wiederherstellen einer Sicherung).
    final id = values['id'] as int? ?? _nextId++;
    if (id >= _nextId) _nextId = id + 1;
    tables[table]!.add({...values, 'id': id});
    return id;
  }

  /// Ohne echte Transaktion: Die Schritte laufen direkt auf den Tabellen.
  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action, {bool? exclusive}) =>
      action(_FakeTransaction(this));

  @override
  Future<int> update(String table, Map<String, Object?> values,
      {String? where, List<Object?>? whereArgs, ConflictAlgorithm? conflictAlgorithm}) async {
    expect(where, 'id = ?');
    final row = tables[table]!.firstWhere((r) => r['id'] == whereArgs!.single);
    row.addAll(values);
    return 1;
  }

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async {
    if (where == null) {
      final count = tables[table]!.length;
      tables[table]!.clear();
      return count;
    }
    expect(where, 'id = ?');
    tables[table]!.removeWhere((r) => r['id'] == whereArgs!.single);
    return 1;
  }

  @override
  Future<List<Map<String, Object?>>> query(String table,
          {bool? distinct,
          List<String>? columns,
          String? where,
          List<Object?>? whereArgs,
          String? groupBy,
          String? having,
          String? orderBy,
          int? limit,
          int? offset}) async =>
      [...tables[table]!];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTransaction implements Transaction {
  _FakeTransaction(this._db);
  final FakeDatabase _db;

  @override
  Future<int> insert(String table, Map<String, Object?> values,
          {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) =>
      _db.insert(table, values);

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) =>
      _db.delete(table, where: where, whereArgs: whereArgs);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Passwortspeicher im Speicher statt im Schlüsselbund.
class MemoryVault implements PasswordVault {
  String? password;

  @override
  Future<String?> read() async => password;

  @override
  Future<void> write(String value) async => password = value;

  @override
  Future<void> delete() async => password = null;
}

/// Vault-Ordner im Speicher: Unterordner → (Dateiname → Inhalt).
class FakeVaultFolder implements VaultFolderAccess {
  final folders = <String, Map<String, String>>{};
  PickedFolder? nextPick = (id: 'vault-1', name: 'Notes');
  bool accessLost = false;
  int writes = 0;

  @override
  Future<PickedFolder?> pickFolder() async => onPick != null ? onPick!() : nextPick;

  @override
  Future<bool> hasAccess(String folderId) async => !accessLost;

  /// Antwort der Vault-Prüfung je Ordner-ID; fehlt sie, ist der Ordner ein Vault.
  final checks = <String, VaultCheck>{};

  /// Wird bei jedem Öffnen der Ordnerauswahl gefragt, wenn gesetzt.
  PickedFolder? Function()? onPick;

  @override
  Future<VaultCheck> checkVault(String folderId) async =>
      checks[folderId] ?? (isVault: true, vaultsInside: const <String>[]);

  @override
  Future<Map<String, String>> readMarkdownFiles(String folderId, String subdir) async {
    if (accessLost) throw const VaultFolderAccessLost();
    return Map.of(folders[subdir] ?? {});
  }

  @override
  Future<void> writeFiles(String folderId, String subdir, Map<String, String> files) async {
    if (accessLost) throw const VaultFolderAccessLost();
    writes += files.length;
    folders.putIfAbsent(subdir, () => {}).addAll(files);
  }
}

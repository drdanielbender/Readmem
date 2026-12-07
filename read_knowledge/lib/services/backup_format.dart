import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import '../data/models.dart';

/// Version des Sicherungsformats. Erhöhen, wenn ältere App-Versionen eine neue
/// Sicherung nicht mehr richtig lesen könnten; [decodeBackup] lehnt dann
/// Sicherungen aus der Zukunft ab, statt Daten still wegzulassen.
const backupFormatVersion = 1;

/// Kennung im Manifest, an der eine Readmem-Sicherung zu erkennen ist.
const backupFormatId = 'readmem-backup';

/// Was in einer Sicherung steckt. Das Format ist auf beiden Plattformen gleich:
/// Eine Sicherung vom Android-Telefon lässt sich auf dem iPhone wiederherstellen.
///
/// Als Datei ist eine Sicherung ein ZIP-Archiv:
///
///     manifest.json   Format, Version, Zeitpunkt, Anzahl Bücher/Highlights
///     library.json    Bücher und Highlights
///     settings.json   Einstellungen der App
///     covers/…        Coverbilder (eigene Fotos und geladene Cover)
///
/// Mit Passwort wird das ganze Archiv verschlüsselt ([encryptBackup]).
class BackupContents {
  BackupContents({
    required this.createdAt,
    required this.appVersion,
    required this.platform,
    required this.books,
    required this.highlights,
    this.settings = const {},
    this.covers = const {},
  });

  final DateTime createdAt;
  final String appVersion;

  /// Betriebssystem, auf dem die Sicherung entstand ("android", "ios").
  final String platform;

  /// Bücher mit ihren IDs; [Highlight.bookId] zeigt auf diese IDs.
  final List<Book> books;
  final List<Highlight> highlights;
  final Map<String, Object?> settings;

  /// Coverbilder nach Buch-ID.
  final Map<int, CoverImage> covers;
}

class CoverImage {
  const CoverImage(this.bytes, {this.extension = 'jpg'});
  final Uint8List bytes;

  /// Dateiendung ohne Punkt.
  final String extension;
}

enum BackupError {
  /// Die Datei ist keine Readmem-Sicherung.
  notABackup,

  /// Die Sicherung stammt aus einer neueren App-Version.
  tooNew,

  /// Die Sicherung ist verschlüsselt und das Passwort fehlt oder ist falsch.
  wrongPassword,

  /// Die Datei ist eine Sicherung, aber beschädigt.
  damaged,
}

class BackupException implements Exception {
  const BackupException(this.error, [this.detail]);
  final BackupError error;
  final Object? detail;

  @override
  String toString() => 'BackupException($error${detail == null ? '' : ': $detail'})';
}

// --- Archiv ------------------------------------------------------------------

Uint8List encodeBackup(BackupContents contents) {
  final archive = Archive();
  final coverFiles = <int, String>{};
  for (final MapEntry(key: bookId, value: cover) in contents.covers.entries) {
    final name = 'covers/book-$bookId.${cover.extension}';
    coverFiles[bookId] = name;
    archive.add(ArchiveFile.bytes(name, cover.bytes));
  }

  final manifest = {
    'format': backupFormatId,
    'formatVersion': backupFormatVersion,
    'createdAt': _date(contents.createdAt),
    'appVersion': contents.appVersion,
    'platform': contents.platform,
    'books': contents.books.length,
    'highlights': contents.highlights.length,
  };
  final library = {
    'books': [
      for (final book in contents.books) _bookToJson(book, coverFiles[book.id]),
    ],
    'highlights': [for (final h in contents.highlights) _highlightToJson(h)],
  };
  const json = JsonEncoder.withIndent('  ');
  archive
    ..add(ArchiveFile.string('manifest.json', json.convert(manifest)))
    ..add(ArchiveFile.string('library.json', json.convert(library)))
    ..add(ArchiveFile.string('settings.json', json.convert(contents.settings)));
  return ZipEncoder().encodeBytes(archive);
}

/// Liest eine Sicherung. Verschlüsselte Sicherungen vorher mit
/// [decryptBackup] entschlüsseln.
BackupContents decodeBackup(Uint8List bytes) {
  if (isEncryptedBackup(bytes)) throw const BackupException(BackupError.wrongPassword);
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (e) {
    throw BackupException(BackupError.notABackup, e);
  }
  Map<String, Object?>? readJson(String name) {
    final file = archive.findFile(name);
    if (file == null) return null;
    try {
      return jsonDecode(utf8.decode(file.content)) as Map<String, Object?>;
    } catch (e) {
      throw BackupException(BackupError.damaged, '$name: $e');
    }
  }

  final manifest = readJson('manifest.json');
  if (manifest == null || manifest['format'] != backupFormatId) {
    throw const BackupException(BackupError.notABackup);
  }
  final version = manifest['formatVersion'];
  if (version is! int) throw const BackupException(BackupError.damaged, 'formatVersion');
  if (version > backupFormatVersion) throw BackupException(BackupError.tooNew, version);

  final library = readJson('library.json');
  if (library == null) throw const BackupException(BackupError.damaged, 'library.json fehlt');
  try {
    final books = <Book>[];
    final covers = <int, CoverImage>{};
    for (final json in (library['books'] as List).cast<Map<String, Object?>>()) {
      final book = _bookFromJson(json);
      books.add(book);
      final coverFile = (json['cover'] as Map<String, Object?>?)?['file'] as String?;
      final data = coverFile == null ? null : archive.findFile(coverFile)?.content;
      if (data != null && data.isNotEmpty) {
        final ext = p.extension(coverFile!).replaceFirst('.', '');
        covers[book.id!] = CoverImage(data, extension: ext.isEmpty ? 'jpg' : ext);
      }
    }
    final ids = {for (final b in books) b.id};
    final highlights = [
      for (final json in (library['highlights'] as List).cast<Map<String, Object?>>())
        _highlightFromJson(json),
    ];
    if (highlights.any((h) => !ids.contains(h.bookId))) {
      throw const BackupException(BackupError.damaged, 'Highlight ohne Buch');
    }
    return BackupContents(
      createdAt: _parseDate(manifest['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      appVersion: manifest['appVersion'] as String? ?? '',
      platform: manifest['platform'] as String? ?? '',
      books: books,
      highlights: highlights,
      settings: readJson('settings.json') ?? const {},
      covers: covers,
    );
  } on BackupException {
    rethrow;
  } catch (e) {
    throw BackupException(BackupError.damaged, e);
  }
}

/// Daten werden als ISO-8601 in UTC gespeichert: lesbar und eindeutig, auch
/// wenn das neue Telefon in einer anderen Zeitzone steht.
String? _date(DateTime? d) => d?.toUtc().toIso8601String();

DateTime? _parseDate(Object? raw) => raw is String ? DateTime.tryParse(raw)?.toLocal() : null;

/// Lesedaten sind Kalendertage ohne Uhrzeit ("2026-11-14").
String? _day(DateTime? d) => d == null
    ? null
    : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? _parseDay(Object? raw) {
  if (raw is! String) return null;
  final d = DateTime.tryParse(raw);
  return d == null ? null : DateTime(d.year, d.month, d.day);
}

Map<String, Object?> _bookToJson(Book book, String? coverFile) {
  final url = book.coverUrl;
  return {
    'id': book.id,
    'title': book.title,
    'authors': book.authors,
    'isbn': book.isbn,
    'year': book.year,
    'source': book.source.name,
    'note': book.note,
    'tags': book.tags,
    'startDate': _day(book.startDate),
    'endDate': _day(book.endDate),
    'addedAt': _date(book.addedAt),
    'cover': {
      // Die Adresse eines geladenen Covers; bei eigenen Fotos gibt es keine.
      'url': url != null && url.startsWith('http') ? url : null,
      'file': coverFile,
    },
  };
}

Book _bookFromJson(Map<String, Object?> json) {
  final cover = json['cover'] as Map<String, Object?>?;
  return Book(
    id: json['id'] as int,
    title: json['title'] as String,
    authors: json['authors'] as String? ?? '',
    coverUrl: cover?['url'] as String?,
    isbn: json['isbn'] as String?,
    year: json['year'] as int?,
    source: BookSource.values.asNameMap()[json['source']] ?? BookSource.manual,
    note: json['note'] as String? ?? '',
    tags: (json['tags'] as List?)?.whereType<String>().toList(),
    startDate: _parseDay(json['startDate']),
    endDate: _parseDay(json['endDate']),
    addedAt: _parseDate(json['addedAt']),
  );
}

Map<String, Object?> _highlightToJson(Highlight h) => {
      'bookId': h.bookId,
      'text': h.text,
      'page': h.page,
      'note': h.note,
      'tags': h.tags,
      'createdAt': _date(h.createdAt),
    };

Highlight _highlightFromJson(Map<String, Object?> json) => Highlight(
      bookId: json['bookId'] as int,
      text: json['text'] as String,
      page: json['page'] as int?,
      note: json['note'] as String? ?? '',
      tags: (json['tags'] as List?)?.whereType<String>().toList(),
      createdAt: _parseDate(json['createdAt']),
    );

// --- Verschlüsselung ----------------------------------------------------------
//
// Aufbau einer verschlüsselten Sicherung:
//
//     "RDMENC01"  8 Byte Kennung
//     Runden      4 Byte (big endian), PBKDF2-HMAC-SHA256
//     Salz        16 Byte
//     Nonce       12 Byte
//     Daten       das ZIP-Archiv, AES-256-GCM
//     MAC         16 Byte
//
// Das Passwort verlässt das Telefon nie; ohne Passwort lässt sich die Datei
// nicht öffnen, auch nicht von uns.

const _magic = 'RDMENC01';
const _saltLength = 16;
const _nonceLength = 12;
const _macLength = 16;
const _headerLength = 8 + 4 + _saltLength + _nonceLength;

/// Runden für die Schlüsselableitung. Mehr Runden bremsen das Durchprobieren
/// von Passwörtern; die Zahl steht in der Datei, kann sich also ändern.
const defaultKeyRounds = 200000;

bool isEncryptedBackup(Uint8List bytes) =>
    bytes.length >= _headerLength && latin1.decode(bytes.sublist(0, 8)) == _magic;

Future<Uint8List> encryptBackup(Uint8List plain, String password,
    {int rounds = defaultKeyRounds}) async {
  final random = Random.secure();
  final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));
  final key = await _deriveKey(password, salt, rounds);
  final box = await AesGcm.with256bits().encrypt(plain, secretKey: key);
  final out = BytesBuilder(copy: false)
    ..add(latin1.encode(_magic))
    ..add((ByteData(4)..setUint32(0, rounds)).buffer.asUint8List())
    ..add(salt)
    ..add(box.nonce)
    ..add(box.cipherText)
    ..add(box.mac.bytes);
  return out.takeBytes();
}

/// Entschlüsselt eine mit [encryptBackup] erstellte Sicherung. Bei falschem
/// Passwort: [BackupError.wrongPassword].
Future<Uint8List> decryptBackup(Uint8List bytes, String password) async {
  if (!isEncryptedBackup(bytes) || bytes.length < _headerLength + _macLength) {
    throw const BackupException(BackupError.notABackup);
  }
  final rounds = ByteData.sublistView(bytes, 8, 12).getUint32(0);
  final salt = bytes.sublist(12, 12 + _saltLength);
  final nonce = bytes.sublist(12 + _saltLength, _headerLength);
  final cipherText = bytes.sublist(_headerLength, bytes.length - _macLength);
  final mac = bytes.sublist(bytes.length - _macLength);
  final key = await _deriveKey(password, salt, rounds);
  try {
    final plain = await AesGcm.with256bits()
        .decrypt(SecretBox(cipherText, nonce: nonce, mac: Mac(mac)), secretKey: key);
    return Uint8List.fromList(plain);
  } on SecretBoxAuthenticationError {
    throw const BackupException(BackupError.wrongPassword);
  }
}

Future<SecretKey> _deriveKey(String password, List<int> salt, int rounds) =>
    Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: rounds, bits: 256)
        .deriveKeyFromPassword(password: password, nonce: salt);

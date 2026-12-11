// Markdown für den Obsidian-Export: eine Datei pro Buch. Readmem gehört nur der
// Block zwischen den beiden Markern; alles außerhalb schreibt der Nutzer und
// bleibt bei jedem Export unberührt.
//
// Alles, was die App selbst in die Datei schreibt (Marker, Feldnamen, "p."),
// ist in jeder App-Sprache gleich: Ein Sprachwechsel ändert den Export nicht.
import '../data/models.dart';

/// Erste Zeile des Readmem-Blocks; ein Obsidian-Kommentar, in der Leseansicht
/// unsichtbar.
const obsidianBlockStart =
    '%% readmem:start – this block is replaced on every export. Write your own notes outside of it. %%';

/// Letzte Zeile des Readmem-Blocks.
const obsidianBlockEnd = '%% readmem:end %%';

const _startPrefix = '%% readmem:start';
const _endPrefix = '%% readmem:end';

/// Ob ein Buch in den Export gehört: Es hat Highlights oder eine Notiz.
bool hasObsidianContent(Book book, List<Highlight> highlights) =>
    highlights.isNotEmpty || book.note.trim().isNotEmpty;

/// Der Readmem-Block eines Buchs, mit beiden Markern und ohne Zeilenumbruch
/// am Ende. Die Highlights stehen in der Reihenfolge, in der sie angelegt
/// wurden; das entspricht meist der Lesereihenfolge.
String renderObsidianBlock(Book book, List<Highlight> highlights) {
  final out = <String>[obsidianBlockStart];
  final note = book.note.trim();
  if (note.isNotEmpty) {
    out.addAll(_lines(note).map(_escapeLineStart));
    out.add('');
  }
  final sorted = [...highlights]..sort((a, b) {
      final byDate = a.createdAt.compareTo(b.createdAt);
      return byDate != 0 ? byDate : (a.id ?? 0).compareTo(b.id ?? 0);
    });
  for (final h in sorted) {
    out.addAll(_highlightLines(h));
  }
  out.add(obsidianBlockEnd);
  return out.join('\n');
}

/// Ein Highlight als Aufzählungspunkt in Anführungszeichen; darunter
/// eingerückt Notiz, Tags und Seite, jeweils nur, wenn vorhanden, und ohne
/// Bezeichnung.
List<String> _highlightLines(Highlight h) {
  final textLines = _lines(h.text.trim());
  final lines = <String>[];
  for (var i = 0; i < textLines.length; i++) {
    final first = i == 0;
    final last = i == textLines.length - 1;
    var line = textLines[i];
    if (first) line = '"$line';
    if (last) line = '$line" ${obsidianBlockId(h)}';
    // Folgezeilen gehören mit zwei Leerzeichen Einrückung zum selben Punkt.
    lines.add(first ? '- $line' : '  ${_escapeLineStart(line)}');
  }

  final note = h.note.trim();
  if (note.isNotEmpty) {
    final noteLines = _lines(note);
    lines.add('\t- ${_escapeLineStart(noteLines.first)}');
    for (final line in noteLines.skip(1)) {
      lines.add('\t  ${_escapeLineStart(line)}');
    }
  }
  final tags = h.tags.map(obsidianTag).where((t) => t.isNotEmpty).toList();
  if (tags.isNotEmpty) lines.add('\t- ${tags.map((t) => '#$t').join(' ')}');
  if (h.page != null) lines.add('\t- p. ${h.page}');
  return lines;
}

/// Kennung, über die man in Obsidian auf ein Highlight verlinken kann
/// ("[[Buch#^rm-…]]"). Sie folgt aus dem Anlagezeitpunkt, nicht aus der
/// Datenbank-ID, damit sie nach dem Wiederherstellen einer Sicherung gleich
/// bleibt.
String obsidianBlockId(Highlight h) =>
    '^rm-${h.createdAt.millisecondsSinceEpoch.toRadixString(36)}';

/// Ein Tag in der Form, die Obsidian als Tag erkennt: Leerraum wird zu "-",
/// erlaubt sind sonst nur Buchstaben, Ziffern, "_", "-" und "/".
String obsidianTag(String tag) => normalizeTag(tag)
    .replaceAll(RegExp(r'\s+'), '-')
    .replaceAll(RegExp(r'[^\p{L}\p{N}_\-/]', unicode: true), '')
    .replaceAll(RegExp(r'-{2,}'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// Neue Datei für ein Buch: Eigenschaften (Frontmatter), dann der Block.
/// Die Eigenschaften schreibt Readmem nur beim Anlegen; danach gehören sie dem
/// Nutzer.
String renderNewObsidianFile(Book book, List<Highlight> highlights) {
  final fm = <String>['---', 'title: ${_yamlString(book.title)}'];
  if (book.authors.trim().isNotEmpty) fm.add('author: ${_yamlString(book.authors.trim())}');
  if (book.year != null) fm.add('year: ${book.year}');
  if (book.isbn case final isbn? when isbn.trim().isNotEmpty) {
    fm.add('isbn: ${_yamlString(isbn.trim())}');
  }
  final tags = book.tags.map(obsidianTag).where((t) => t.isNotEmpty).toList();
  if (tags.isNotEmpty) {
    fm.add('tags:');
    fm.addAll(tags.map((t) => '  - $t'));
  }
  fm.add('readmem_id: ${book.id}');
  fm.add('---');
  return '${fm.join('\n')}\n\n${renderObsidianBlock(book, highlights)}\n';
}

/// Ersetzt den Readmem-Block in einer vorhandenen Datei. Null, wenn die Datei
/// keinen vollständigen Block hat (der Nutzer hat die Marker gelöscht): Dann
/// fasst der Export die Datei nicht an.
String? replaceObsidianBlock(String existing, String block) {
  final lines = existing.split('\n');
  final start = lines.indexWhere((l) => l.trimLeft().startsWith(_startPrefix));
  if (start < 0) return null;
  final end = lines.indexWhere((l) => l.trimLeft().startsWith(_endPrefix), start + 1);
  if (end < 0) return null;
  return [...lines.sublist(0, start), block, ...lines.sublist(end + 1)].join('\n');
}

/// Ob eine Datei einen vollständigen Readmem-Block enthält.
bool hasObsidianBlock(String content) => replaceObsidianBlock(content, '') != null;

/// Dateiname (ohne ".md") für ein Buch: "Autor – Titel". Zeichen, die in
/// Dateinamen oder Obsidian-Links nicht gehen, werden zu Leerzeichen.
String obsidianFileBaseName(Book book) {
  final authors = book.authors.trim();
  final title = book.title.trim();
  var name = authors.isEmpty ? title : '$authors – $title';
  name = name
      .replaceAll(RegExp(r'[\\/:*?"<>|#^\[\]\x00-\x1F]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (name.length > 120) name = name.substring(0, 120).trim();
  // Kein Punkt am Anfang (versteckte Datei) oder am Ende.
  name = name.replaceAll(RegExp(r'^\.+|\.+$'), '').trim();
  return name.isEmpty ? 'Book ${book.id}' : name;
}

List<String> _lines(String text) =>
    text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n').map((l) => l.trimRight()).toList();

/// Verhindert, dass eine Zeile aus Nutzertext als Überschrift, Zitat, Liste
/// oder Trennlinie gelesen wird. "#tag" am Zeilenanfang bleibt ein Tag.
String _escapeLineStart(String line) {
  final m = RegExp(r'^(\s*)(.*)$').firstMatch(line)!;
  final indent = m.group(1)!;
  final rest = m.group(2)!;
  // "-", "=", "*", "_" und "+" am Anfang können Liste, Trennlinie oder
  // Unterstreichung einer Überschrift sein; der Rückstrich schadet sonst nicht.
  if (RegExp(r'^(#{1,6}(\s|$)|>|[-+*=_]|\d+[.)](\s|$))').hasMatch(rest)) {
    final digits = RegExp(r'^(\d+)([.)])').firstMatch(rest);
    if (digits != null) return '$indent${digits.group(1)}\\${rest.substring(digits.group(1)!.length)}';
    return '$indent\\$rest';
  }
  return line;
}

String _yamlString(String value) =>
    '"${value.replaceAll('\\', '\\\\').replaceAll('"', '\\"').replaceAll('\n', ' ')}"';

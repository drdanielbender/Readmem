import '../data/models.dart';
import '../l10n/app_localizations.dart';

/// Text, mit dem ein Highlight über das Teilen-Menü des Telefons geht:
///
///     „Zitat“
///     — Autor, Titel, S. 42
///
///     Eigene Notiz            (nur mit [includeNote] und wenn es eine gibt)
///
///     via Readmem
String highlightShareText({
  required Highlight highlight,
  required Book book,
  required AppLocalizations l10n,
  required bool includeNote,
}) {
  final source = [
    if (book.authors.trim().isNotEmpty) book.authors.trim(),
    if (book.title.trim().isNotEmpty) book.title.trim(),
    if (highlight.page case final page?) l10n.pageShort(page),
  ];
  final note = highlight.note.trim();
  return [
    [
      l10n.shareQuote(highlight.text.trim()),
      if (source.isNotEmpty) '— ${source.join(', ')}',
    ].join('\n'),
    if (includeNote && note.isNotEmpty) note,
    l10n.shareFooter(l10n.appTitle),
  ].join('\n\n');
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/library_store.dart';
import '../data/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import '../widgets/book_cover.dart';
import '../widgets/share_highlight_sheet.dart';
import '../widgets/tag_editor.dart';
import 'capture_flow.dart';
import 'highlight_form_screen.dart';
import '../widgets/text_menu.dart';

/// Ein Buch mit Lesezeitraum, Tags, Notiz und allen Highlights.
class BookScreen extends StatefulWidget {
  const BookScreen({super.key, required this.bookId});
  final int bookId;

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> {
  late final LibraryStore _store = context.read<LibraryStore>();
  late final TextEditingController _note = TextEditingController(
    text: _store.bookById(widget.bookId)?.note ?? '',
  );
  Timer? _noteTimer;

  @override
  void dispose() {
    // Eine noch nicht gespeicherte Notiz beim Verlassen sichern.
    if (_noteTimer?.isActive ?? false) {
      _noteTimer!.cancel();
      _saveNote();
    }
    _note.dispose();
    super.dispose();
  }

  void _onNoteChanged(String _) {
    _noteTimer?.cancel();
    _noteTimer = Timer(const Duration(milliseconds: 600), _saveNote);
  }

  void _saveNote() {
    final book = _store.bookById(widget.bookId);
    if (book == null || book.note == _note.text) return;
    book.note = _note.text;
    _store.updateBook(book);
  }

  Future<void> _confirmDelete(Book book) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteBookTitle),
        content: Text(l10n.deleteBookBody(book.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _noteTimer?.cancel();
    navigator.pop();
    await _store.deleteBook(book);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final store = context.watch<LibraryStore>();
    final book = store.bookById(widget.bookId);
    // Das Buch wurde gerade gelöscht; die Seite schließt sich.
    if (book == null) return const Scaffold();
    final highlights = store.highlightsOf(book.id!);

    return Scaffold(
      appBar: AppBar(
        actions: [
          PopupMenuButton<bool>(
            onSelected: (_) => _confirmDelete(book),
            itemBuilder: (context) => [
              PopupMenuItem(value: true, child: Text(l10n.delete)),
            ],
          ),
        ],
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        // Unten Platz lassen, damit der Knopf kein Highlight verdeckt.
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 104),
        children: [
          _Header(book: book, highlightCount: highlights.length),
          const SizedBox(height: 24),
          _PeriodCard(book: book),
          const SizedBox(height: 24),
          _SectionTitle(l10n.tagsHeading),
          TagEditor(
            tags: book.tags,
            suggestions: store.allTags,
            onChanged: (tags) {
              book.tags = tags;
              store.updateBook(book);
            },
          ),
          const SizedBox(height: 24),
          _SectionTitle(l10n.bookNoteHeading),
          TextField(
            contextMenuBuilder: menuWithoutScanText,
            controller: _note,
            onChanged: _onNoteChanged,
            minLines: 2,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: l10n.bookNoteHint),
          ),
          const SizedBox(height: 28),
          _SectionTitle(l10n.highlightsHeading),
          if (highlights.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                l10n.noHighlights,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            )
          else
            for (final highlight in highlights)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _HighlightCard(highlight: highlight),
              ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.photo_camera_outlined),
        label: Text(l10n.addHighlight),
        onPressed: () => captureHighlight(context, book.id!),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.book, required this.highlightCount});
  final Book book;
  final int highlightCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 116,
          child: Hero(
            tag: 'cover-${book.id}',
            child: BookCover(
              title: book.title,
              authors: book.authors,
              coverUrl: book.coverUrl,
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                book.title,
                style: theme.textTheme.headlineSmall?.copyWith(height: 1.15),
              ),
              if (book.authors.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(book.authors, style: theme.textTheme.titleMedium),
                ),
              if (book.year != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '${book.year}',
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: highlightColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  context.l10n.highlightCount(highlightCount),
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Beginn und Ende der Lektüre. Ohne eigene Angabe gilt der Vorschlag aus dem
/// ersten und letzten Highlight; ein Antippen setzt das Datum von Hand.
class _PeriodCard extends StatelessWidget {
  const _PeriodCard({required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final store = context.read<LibraryStore>();
    final suggested = store.suggestedPeriodOf(book);
    final effective = store.periodOf(book);
    final today = dateOnly(DateTime.now());

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _DateRow(
            icon: Icons.play_arrow_outlined,
            label: l10n.dateStarted,
            manual: book.startDate,
            suggested: suggested.start,
            firstDate: DateTime(1950),
            // Der Beginn kann nicht nach dem Ende liegen.
            lastDate: effective.end ?? today,
            onChanged: (date) {
              book.startDate = date;
              store.updateBook(book);
            },
          ),
          const Divider(height: 1, indent: 56),
          _DateRow(
            icon: Icons.flag_outlined,
            label: l10n.dateFinished,
            manual: book.endDate,
            suggested: suggested.end,
            firstDate: effective.start ?? DateTime(1950),
            lastDate: today,
            onChanged: (date) {
              book.endDate = date;
              store.updateBook(book);
            },
          ),
        ],
      ),
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.icon,
    required this.label,
    required this.manual,
    required this.suggested,
    required this.firstDate,
    required this.lastDate,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final DateTime? manual;
  final DateTime? suggested;
  final DateTime firstDate;
  final DateTime lastDate;

  /// Neues manuelles Datum; null stellt den Vorschlag wieder her.
  final ValueChanged<DateTime?> onChanged;

  Future<void> _pick(BuildContext context) async {
    // Der Kalender verlangt first <= initial <= last.
    final last = lastDate.isBefore(firstDate) ? firstDate : lastDate;
    var initial = manual ?? suggested ?? dateOnly(DateTime.now());
    if (initial.isBefore(firstDate)) initial = firstDate;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: last,
      helpText: label,
    );
    if (picked != null) onChanged(dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final value = manual ?? suggested;
    final isSuggestion = manual == null && suggested != null;

    return ListTile(
      leading: Icon(icon),
      title: Text(label, style: theme.textTheme.bodyMedium),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value == null ? l10n.dateNotSet : context.formatDate(value),
            style: theme.textTheme.titleMedium?.copyWith(
              color: value == null ? theme.colorScheme.onSurfaceVariant : null,
            ),
          ),
          if (isSuggestion)
            Text(
              l10n.dateSuggested,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
        ],
      ),
      trailing: manual == null
          ? const Icon(Icons.edit_calendar_outlined)
          : IconButton(
              icon: const Icon(Icons.restart_alt),
              tooltip: suggested == null ? l10n.dateClear : l10n.dateUseSuggestion,
              onPressed: () => onChanged(null),
            ),
      onTap: () => _pick(context),
    );
  }
}

enum _HighlightAction { share, copy, edit, delete }

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({required this.highlight});
  final Highlight highlight;

  void _edit(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => HighlightFormScreen(bookId: highlight.bookId, highlight: highlight),
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.copied;
    await Clipboard.setData(ClipboardData(text: highlight.text));
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = context.l10n;
    final store = context.read<LibraryStore>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteHighlightTitle),
        content: Text(l10n.deleteHighlightBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) await store.deleteHighlight(highlight);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _edit(context),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ColoredBox(
                color: highlightColor,
                child: SizedBox(width: 5),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 4, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Text(highlight.text, style: quoteStyle(context)),
                      ),
                      if (highlight.note.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 10, right: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 2,
                                  right: 6,
                                ),
                                child: Icon(
                                  Icons.edit_note,
                                  size: 18,
                                  color: muted,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  highlight.note,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (highlight.tags.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 10, right: 12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 2,
                            children: [
                              for (final tag in highlight.tags)
                                Text(
                                  '#$tag',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              [
                                if (highlight.page case final page?) l10n.pageShort(page),
                                context.formatDate(highlight.createdAt),
                              ].join(' · '),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: muted,
                              ),
                            ),
                          ),
                          PopupMenuButton<_HighlightAction>(
                            icon: Icon(Icons.more_horiz, color: muted),
                            onSelected: (action) => switch (action) {
                              _HighlightAction.share => shareHighlight(
                                  context,
                                  highlight,
                                ),
                              _HighlightAction.copy => _copy(context),
                              _HighlightAction.edit => _edit(context),
                              _HighlightAction.delete => _delete(context),
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: _HighlightAction.share,
                                child: Text(l10n.share),
                              ),
                              PopupMenuItem(
                                value: _HighlightAction.copy,
                                child: Text(l10n.copy),
                              ),
                              PopupMenuItem(
                                value: _HighlightAction.edit,
                                child: Text(l10n.edit),
                              ),
                              PopupMenuItem(
                                value: _HighlightAction.delete,
                                child: Text(l10n.delete),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

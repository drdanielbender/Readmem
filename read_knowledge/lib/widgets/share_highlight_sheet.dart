import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/library_store.dart';
import '../data/models.dart';
import '../data/settings_store.dart';
import '../l10n/l10n.dart';
import '../services/share_text.dart';

/// Öffnet das Teilen-Menü des Systems. In Tests austauschbar.
@visibleForTesting
Future<void> Function(ShareParams params) shareSink =
    (params) => SharePlus.instance.share(params);

/// Teilt ein Highlight über das Teilen-Menü von Android bzw. iOS.
///
/// Hat das Highlight eine Notiz, fragt zuerst ein Blatt, ob sie mitgehen soll,
/// und zeigt den fertigen Text. Ohne Notiz gibt es nichts zu wählen; das
/// Teilen-Menü öffnet sich gleich.
Future<void> shareHighlight(BuildContext context, Highlight highlight) async {
  final book = context.read<LibraryStore>().bookById(highlight.bookId);
  if (book == null) return;
  if (highlight.note.trim().isEmpty) {
    final text = highlightShareText(
      highlight: highlight,
      book: book,
      l10n: context.l10n,
      includeNote: false,
    );
    await _share(context, text, book);
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _ShareSheet(highlight: highlight, book: book),
  );
}

Future<void> _share(BuildContext context, String text, Book book) =>
    shareSink(ShareParams(
      text: text,
      // Betreff, falls jemand per E-Mail teilt.
      subject: book.title,
      // Auf dem iPad hängt das Menü als Popover an dieser Stelle.
      sharePositionOrigin: _originOf(context),
    ));

Rect? _originOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

class _ShareSheet extends StatelessWidget {
  const _ShareSheet({required this.highlight, required this.book});
  final Highlight highlight;
  final Book book;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings = context.watch<SettingsStore>();
    final includeNote = settings.shareIncludeNote;
    final text = highlightShareText(
      highlight: highlight,
      book: book,
      l10n: l10n,
      includeNote: includeNote,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.shareTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          // Vorschau: genau der Text, der geteilt wird.
          Flexible(
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Text(text, key: const Key('sharePreview'), style: theme.textTheme.bodyMedium),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.shareIncludeNote),
            subtitle: Text(l10n.shareIncludeNoteHint),
            value: includeNote,
            onChanged: settings.setShareIncludeNote,
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (buttonContext) => FilledButton.icon(
              icon: Icon(Icons.adaptive.share),
              label: Text(l10n.share),
              onPressed: () async {
                final navigator = Navigator.of(context);
                await _share(buttonContext, text, book);
                if (navigator.mounted) navigator.pop();
              },
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/library_store.dart';
import '../data/models.dart';
import '../data/settings_store.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import '../widgets/book_cover.dart';
import 'add_book_screen.dart';
import '../widgets/backup_actions.dart';
import 'book_screen.dart';
import 'settings_screen.dart';
import '../widgets/text_menu.dart';

/// Startseite: alle Bücher als Cover-Raster, in der gewählten Reihenfolge
/// (anfangs zuletzt benutzte zuerst).
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _filterController = TextEditingController();

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  String get _filter => _filterController.text.trim();

  bool _matches(Book book) {
    // Ohne Rücksicht auf Akzente: "horvath" findet "Horváth".
    final q = foldAccents(_filter);
    if (q.isEmpty) return true;
    return foldAccents(book.title).contains(q) ||
        foldAccents(book.authors).contains(q) ||
        book.tags.any((t) => foldAccents(t).contains(q));
  }

  /// Öffnet die Buchsuche; ein Suchbegriff aus der Bibliothek ist dort
  /// schon eingetragen.
  void _openAddBook() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddBookScreen(initialQuery: _filter),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final store = context.watch<LibraryStore>();
    final settings = context.watch<SettingsStore>();
    final books = store.sortedBooks(settings.librarySort).where(_matches).toList();

    return Scaffold(
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverAppBar(
            pinned: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: l10n.settingsTitle,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.libraryTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
            ),
          ),
          if (store.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyLibrary(),
            )
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        contextMenuBuilder: menuWithoutScanText,
                        controller: _filterController,
                        onChanged: (_) => setState(() {}),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: l10n.libraryFilterHint,
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                          suffixIcon: _filterController.text.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.close),
                                  tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                                  onPressed: () => setState(_filterController.clear),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    _SortButton(
                      value: settings.librarySort,
                      onSelected: settings.setLibrarySort,
                    ),
                  ],
                ),
              ),
            ),
            if (books.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 0, 32, 120),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(l10n.libraryNoMatch, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      // Das Buch ist noch nicht da: gleich in der Buchdatenbank suchen.
                      FilledButton.tonalIcon(
                        onPressed: _openAddBook,
                        icon: const Icon(Icons.add),
                        label: Text(
                          l10n.librarySearchDatabase(_filter),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                // Unten Platz lassen, damit der Knopf kein Buch verdeckt.
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 104),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 20.0;
                    final width = constraints.crossAxisExtent;
                    final columns = (width / 190).floor().clamp(2, 6);
                    final tileWidth = (width - spacing * (columns - 1)) / columns;
                    // Cover im Format 2:3, darunter Titel (2 Zeilen), Autor und
                    // Zeitraum; die Texthöhe wächst mit der Schriftgröße des Systems.
                    final textHeight = MediaQuery.textScalerOf(context).scale(76);
                    return SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: spacing,
                        mainAxisSpacing: 12,
                        mainAxisExtent: tileWidth * 1.5 + 10 + textHeight,
                      ),
                      itemCount: books.length,
                      itemBuilder: (context, index) => _BookTile(book: books[index]),
                    );
                  },
                ),
              ),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(l10n.addBook),
        onPressed: _openAddBook,
      ),
    );
  }
}

/// Menü für die Reihenfolge der Bücher; die aktuelle ist abgehakt.
class _SortButton extends StatelessWidget {
  const _SortButton({required this.value, required this.onSelected});
  final LibrarySort value;
  final ValueChanged<LibrarySort> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String label(LibrarySort sort) => switch (sort) {
          LibrarySort.recent => l10n.sortRecent,
          LibrarySort.added => l10n.sortAdded,
          LibrarySort.title => l10n.sortTitle,
          LibrarySort.author => l10n.sortAuthor,
          LibrarySort.highlights => l10n.sortHighlights,
        };
    return PopupMenuButton<LibrarySort>(
      icon: const Icon(Icons.sort),
      tooltip: '${l10n.librarySort}: ${label(value)}',
      initialValue: value,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final sort in LibrarySort.values)
          CheckedPopupMenuItem(
            value: sort,
            checked: sort == value,
            child: Text(label(sort)),
          ),
      ],
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 0, 40, 120),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.auto_stories_outlined,
            size: 64,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 20),
          Text(
            context.l10n.libraryEmptyTitle,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.libraryEmptyBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          // Für den ersten Start auf einem neuen Telefon.
          TextButton.icon(
            onPressed: () => restoreBackup(context),
            icon: const Icon(Icons.settings_backup_restore),
            label: Text(context.l10n.backupRestore),
          ),
        ],
      ),
    );
  }
}

class _BookTile extends StatelessWidget {
  const _BookTile({required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<LibraryStore>();
    final count = store.highlightsOf(book.id!).length;
    final period = store.periodOf(book);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => BookScreen(bookId: book.id!)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Hero(
                tag: 'cover-${book.id}',
                child: BookCover(
                  title: book.title,
                  authors: book.authors,
                  coverUrl: book.coverUrl,
                ),
              ),
              if (count > 0)
                Positioned(right: 6, bottom: 6, child: _CountBadge(count: count)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            book.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(height: 1.2),
          ),
          if (book.authors.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                book.authors,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: muted,
              ),
            ),
          if (context.formatPeriod(period.start, period.end) case final text?)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: muted,
              ),
            ),
        ],
      ),
    );
  }
}

/// Zahl der Highlights als kleiner Textmarker-Aufkleber auf dem Cover.
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.highlightCount(count),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 3, 8, 3),
        decoration: BoxDecoration(
          color: highlightColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.format_quote_rounded,
              size: 14,
              color: brandPaper,
            ),
            const SizedBox(width: 2),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: brandPaper,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

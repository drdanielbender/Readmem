import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/library_store.dart';
import '../data/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import '../widgets/book_cover.dart';
import 'add_book_screen.dart';
import 'book_screen.dart';
import 'settings_screen.dart';

/// Startseite: alle Bücher als Cover-Raster, zuletzt benutzte zuerst.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _filter = '';

  bool _matches(Book book) {
    final q = _filter.trim().toLowerCase();
    if (q.isEmpty) return true;
    return book.title.toLowerCase().contains(q) ||
        book.authors.toLowerCase().contains(q) ||
        book.tags.any((t) => t.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final store = context.watch<LibraryStore>();
    final books = store.books.where(_matches).toList();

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
                  MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                ),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Semantics(
                header: true,
                child: Text(l10n.libraryTitle, style: Theme.of(context).textTheme.headlineLarge),
              ),
            ),
          ),
          if (store.isEmpty)
            const SliverFillRemaining(hasScrollBody: false, child: _EmptyLibrary())
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: TextField(
                  onChanged: (value) => setState(() => _filter = value),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l10n.libraryFilterHint,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                  ),
                ),
              ),
            ),
            if (books.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: Text(l10n.libraryNoMatch)),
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
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AddBookScreen()),
        ),
      ),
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
          Icon(Icons.auto_stories_outlined, size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 20),
          Text(
            context.l10n.libraryEmptyTitle,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.libraryEmptyBody,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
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
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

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
              child: Text(book.authors, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
            ),
          if (context.formatPeriod(period.start, period.end) case final text?)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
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
          color: highlightYellow,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.format_quote_rounded, size: 14, color: Colors.black87),
            const SizedBox(width: 2),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

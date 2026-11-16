import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/library_store.dart';
import '../data/models.dart';
import '../l10n/l10n.dart';
import '../services/book_search.dart';
import '../widgets/book_cover.dart';
import 'book_screen.dart';
import 'manual_book_screen.dart';

/// Buch in der Buchdatenbank suchen und in die Bibliothek übernehmen.
class AddBookScreen extends StatefulWidget {
  const AddBookScreen({super.key, this.search});

  /// Nur für Tests austauschbar.
  final BookSearch? search;

  @override
  State<AddBookScreen> createState() => _AddBookScreenState();
}

enum _Status { idle, loading, done, failed }

class _AddBookScreenState extends State<AddBookScreen> {
  late final BookSearch _search = widget.search ?? BookSearch();
  final _controller = TextEditingController();
  Timer? _debounce;

  _Status _status = _Status.idle;
  List<BookHit> _hits = const [];

  /// Wurde Google Books für die aktuelle Suche schon befragt?
  bool _googleAsked = false;
  bool _googleLoading = false;

  /// Zählt Suchläufe, damit eine späte Antwort keine neuere überschreibt.
  int _run = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    if (widget.search == null) _search.close();
    super.dispose();
  }

  String get _query => _controller.text.trim();

  void _onChanged(String _) {
    _debounce?.cancel();
    if (_query.length < 2) {
      _run++;
      setState(() {
        _status = _Status.idle;
        _hits = const [];
      });
      return;
    }
    setState(() {}); // Löschen-Knopf im Suchfeld aktualisieren
    _debounce = Timer(const Duration(milliseconds: 450), _startSearch);
  }

  Future<void> _startSearch() async {
    _debounce?.cancel();
    final query = _query;
    if (query.length < 2) return;
    final run = ++_run;
    final language = Localizations.localeOf(context).languageCode;
    setState(() {
      _status = _Status.loading;
      _googleAsked = false;
    });
    try {
      final hits = await _search.search(query, language: language);
      if (!mounted || run != _run) return;
      setState(() {
        _hits = hits;
        _status = _Status.done;
        // Kam die Antwort schon von Google, gibt es dort nichts mehr zu holen.
        _googleAsked = hits.any((h) => h.source == BookSource.googleBooks);
      });
    } catch (_) {
      if (!mounted || run != _run) return;
      setState(() {
        _hits = const [];
        _status = _Status.failed;
      });
    }
  }

  /// Ergänzt die Treffer um Google Books, wenn das Buch nicht dabei ist.
  Future<void> _addGoogleHits() async {
    final run = _run;
    final language = Localizations.localeOf(context).languageCode;
    setState(() => _googleLoading = true);
    try {
      final extra = await _search.searchGoogle(_query, language: language);
      if (!mounted || run != _run) return;
      setState(() => _hits = mergeHits(_hits, extra));
    } catch (_) {
      // Die vorhandenen Treffer bleiben stehen; der Knopf verschwindet.
    } finally {
      if (mounted && run == _run) {
        setState(() {
          _googleAsked = true;
          _googleLoading = false;
        });
      }
    }
  }

  Future<void> _choose(BookHit hit) async {
    final store = context.read<LibraryStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;

    // Ein Buch, das schon in der Bibliothek steht, wird geöffnet statt verdoppelt.
    var book = store.findDuplicate(hit.title, hit.authors);
    if (book == null) {
      book = await store.addBook(hit.toBook());
      messenger.showSnackBar(SnackBar(content: Text(l10n.bookAdded(book.title))));
    }
    final bookId = book.id!;
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => BookScreen(bookId: bookId)),
    );
  }

  Future<void> _enterManually() async {
    final navigator = Navigator.of(context);
    final book = await navigator.push<Book>(
      MaterialPageRoute(builder: (_) => ManualBookScreen(initialTitle: _query)),
    );
    if (book == null || !mounted) return;
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => BookScreen(bookId: book.id!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.searchTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(68),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: (_) => _startSearch(),
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                        onPressed: () {
                          _controller.clear();
                          _onChanged('');
                        },
                      ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 2,
            child: _status == _Status.loading ? const LinearProgressIndicator() : null,
          ),
          Expanded(child: _body(context)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l10n = context.l10n;
    final manualButton = OutlinedButton.icon(
      onPressed: _enterManually,
      icon: const Icon(Icons.edit_outlined),
      label: Text(l10n.enterManually),
    );

    switch (_status) {
      case _Status.idle:
        return _Message(icon: Icons.menu_book_outlined, text: l10n.searchPrompt, action: manualButton);
      case _Status.failed:
        return _Message(
          icon: Icons.cloud_off_outlined,
          text: l10n.searchError,
          action: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.tonal(onPressed: _startSearch, child: Text(l10n.searchRetry)),
              manualButton,
            ],
          ),
        );
      case _Status.loading when _hits.isEmpty:
        return const SizedBox.shrink();
      case _Status.done when _hits.isEmpty:
        return _Message(icon: Icons.search_off, text: l10n.searchNoResults, action: manualButton);
      case _Status.loading || _Status.done:
        final showGoogle = _search.googleAvailable && !_googleAsked && _status == _Status.done;
        return ListView.builder(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(top: 4, bottom: 32),
          itemCount: _hits.length + 1,
          itemBuilder: (context, index) {
            if (index < _hits.length) {
              return _HitTile(hit: _hits[index], onTap: () => _choose(_hits[index]));
            }
            // Am Ende der Liste: Wege für den Fall, dass das Buch nicht dabei ist.
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                spacing: 8,
                children: [
                  if (showGoogle)
                    FilledButton.tonal(
                      onPressed: _googleLoading ? null : _addGoogleHits,
                      child: Text(l10n.searchMoreGoogle),
                    ),
                  manualButton,
                ],
              ),
            );
          },
        );
    }
  }
}

class _HitTile extends StatelessWidget {
  const _HitTile({required this.hit, required this.onTap});
  final BookHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final inLibrary =
        context.watch<LibraryStore>().findDuplicate(hit.title, hit.authors) != null;
    final details = [
      if (hit.year != null) '${hit.year}',
      if (hit.source == BookSource.googleBooks) 'Google Books',
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 52,
              child: BookCover(
                title: hit.title,
                coverUrl: hit.thumbUrl,
                radius: 4,
                elevated: false,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hit.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(height: 1.2),
                  ),
                  if (hit.authors.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        hit.authors,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  if (details.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(details, style: muted),
                    ),
                  if (inLibrary)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        context.l10n.searchInLibrary,
                        style: muted?.copyWith(color: theme.colorScheme.primary),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              inLibrary ? Icons.check_circle : Icons.add_circle_outline,
              color: theme.colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(40, 56, 40, 24),
      child: Column(
        children: [
          Icon(icon, size: 48, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

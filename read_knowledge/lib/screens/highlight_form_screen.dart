import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/library_store.dart';
import '../data/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import '../widgets/tag_editor.dart';

/// Highlight anlegen (mit dem markierten Text aus dem Foto) oder ein
/// bestehendes bearbeiten: Text korrigieren, Notiz und Tags ergänzen.
/// Schließt mit true, wenn gespeichert wurde.
class HighlightFormScreen extends StatefulWidget {
  const HighlightFormScreen({
    super.key,
    required this.bookId,
    this.highlight,
    this.initialText = '',
  });

  final int bookId;

  /// Das zu bearbeitende Highlight; null legt ein neues an.
  final Highlight? highlight;
  final String initialText;

  @override
  State<HighlightFormScreen> createState() => _HighlightFormScreenState();
}

class _HighlightFormScreenState extends State<HighlightFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tagEditorKey = GlobalKey<TagEditorState>();
  late final _text = TextEditingController(text: widget.highlight?.text ?? widget.initialText);
  late final _note = TextEditingController(text: widget.highlight?.note ?? '');
  late List<String> _tags = [...?widget.highlight?.tags];
  bool _saving = false;

  bool get _isNew => widget.highlight == null;

  @override
  void dispose() {
    _text.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Gibt es Eingaben, die beim Verlassen verloren gingen? Bei einem neuen
  /// Highlight zählt der Text aus dem Foto nicht; er lässt sich erneut markieren.
  bool get _hasUnsavedChanges {
    final original = widget.highlight;
    final originalTags = original?.tags ?? const <String>[];
    return _text.text != (original?.text ?? widget.initialText) ||
        _note.text != (original?.note ?? '') ||
        _tags.join('\n') != originalTags.join('\n');
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final tags = _tagEditorKey.currentState?.commitPending() ?? _tags;
    final store = context.read<LibraryStore>();
    final highlight = widget.highlight ?? Highlight(bookId: widget.bookId, text: '');
    highlight
      ..text = _text.text.trim()
      ..note = _note.text.trim()
      ..tags = tags;
    await store.saveHighlight(highlight);
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _confirmDiscard() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.discardTitle),
        content: Text(l10n.discardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    if (discard == true) navigator.pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final sectionStyle =
        theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary);

    return ListenableBuilder(
      listenable: Listenable.merge([_text, _note]),
      builder: (context, child) => PopScope(
        canPop: _saving || !_hasUnsavedChanges,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmDiscard();
        },
        child: child!,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isNew ? l10n.newHighlight : l10n.editHighlight),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Text(l10n.fieldHighlightText, style: sectionStyle),
              const SizedBox(height: 10),
              TextFormField(
                controller: _text,
                minLines: 3,
                maxLines: null,
                style: quoteStyle(context),
                textCapitalization: TextCapitalization.sentences,
                validator: (value) =>
                    value == null || value.trim().isEmpty ? l10n.fieldHighlightTextEmpty : null,
              ),
              const SizedBox(height: 24),
              Text(l10n.fieldNote, style: sectionStyle),
              const SizedBox(height: 10),
              TextFormField(
                controller: _note,
                minLines: 2,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 24),
              Text(l10n.tagsHeading, style: sectionStyle),
              const SizedBox(height: 10),
              TagEditor(
                key: _tagEditorKey,
                tags: _tags,
                suggestions: context.read<LibraryStore>().allTags,
                onChanged: (tags) => setState(() => _tags = tags),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

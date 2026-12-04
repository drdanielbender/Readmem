import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/l10n.dart';
import 'text_menu.dart';

/// Tags als Chips mit Eingabefeld. Während der Eingabe werden bereits anderswo
/// vergebene Tags zum Antippen vorgeschlagen.
class TagEditor extends StatefulWidget {
  const TagEditor({
    super.key,
    required this.tags,
    required this.onChanged,
    this.suggestions = const [],
  });

  final List<String> tags;
  final ValueChanged<List<String>> onChanged;
  final List<String> suggestions;

  @override
  State<TagEditor> createState() => TagEditorState();
}

class TagEditorState extends State<TagEditor> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // Getippter, aber nicht bestätigter Text soll nicht verloren gehen.
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) commitPending();
      // Vorschläge erscheinen nur, solange das Feld den Fokus hat.
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Übernimmt Text, der noch im Eingabefeld steht, als Tag und gibt die
  /// danach gültige Tag-Liste zurück.
  List<String> commitPending() => _add(_controller.text);

  List<String> _add(String raw) {
    final updated = addTag(widget.tags, raw);
    if (_controller.text.isNotEmpty) {
      _controller.clear();
      if (mounted) setState(() {});
    }
    if (!identical(updated, widget.tags)) widget.onChanged(updated);
    return updated;
  }

  @override
  Widget build(BuildContext context) {
    final typed = normalizeTag(_controller.text).toLowerCase();
    final used = {for (final t in widget.tags) t.toLowerCase()};
    final suggestions = !_focusNode.hasFocus
        ? const <String>[]
        : widget.suggestions
            .where((s) => !used.contains(s.toLowerCase()) && s.toLowerCase().contains(typed))
            .take(6)
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.tags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final tag in widget.tags)
                  InputChip(
                    label: Text('#$tag'),
                    onDeleted: () =>
                        widget.onChanged(widget.tags.where((t) => t != tag).toList()),
                  ),
              ],
            ),
          ),
        TextField(
          contextMenuBuilder: menuWithoutScanText,
          controller: _controller,
          focusNode: _focusNode,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          decoration: InputDecoration(
            hintText: context.l10n.addTagHint,
            isDense: true,
            prefixIcon: const Icon(Icons.tag, size: 20),
            suffixIcon: typed.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.add),
                    tooltip: context.l10n.addTagHint,
                    onPressed: () => _add(_controller.text),
                  ),
          ),
          // Ein Komma schließt den Tag ab, wie die Eingabetaste.
          onChanged: (value) => value.endsWith(',')
              ? _add(value.substring(0, value.length - 1))
              : setState(() {}),
          onSubmitted: _add,
        ),
        if (suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final suggestion in suggestions)
                  ActionChip(
                    label: Text('#$suggestion'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _add(suggestion),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

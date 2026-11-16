import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/ocr.dart';
import '../theme.dart';
import '../widgets/selection_view.dart';
import 'highlight_form_screen.dart';

/// Wie die Markier-Seite verlassen wurde.
enum SelectTextOutcome { saved, retake }

/// Erkennt den Text im Foto und lässt Anfang und Ende der Passage markieren.
class SelectTextScreen extends StatefulWidget {
  const SelectTextScreen({super.key, required this.bookId, required this.imagePath});
  final int bookId;
  final String imagePath;

  @override
  State<SelectTextScreen> createState() => _SelectTextScreenState();
}

class _SelectTextScreenState extends State<SelectTextScreen> {
  OcrResult? _result;
  bool _failed = false;
  Selection? _selection;
  bool _showBoxes = false;

  @override
  void initState() {
    super.initState();
    _recognize();
  }

  Future<void> _recognize() async {
    try {
      final result = await recognizeText(widget.imagePath);
      if (mounted) setState(() => _result = result);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  String get _selectedText {
    final selection = _selection;
    final result = _result;
    if (selection == null || result == null) return '';
    return composeText(selection.wordsIn(result.words));
  }

  Future<void> _continue() async {
    final navigator = Navigator.of(context);
    final saved = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) => HighlightFormScreen(bookId: widget.bookId, initialText: _selectedText),
      ),
    );
    // Nach dem Speichern zurück zum Buch; sonst bleibt die Markierung zum Anpassen.
    if (saved == true) navigator.pop(SelectTextOutcome.saved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result = _result;
    final hasWords = result != null && result.words.isNotEmpty;

    final Widget body;
    if (_failed || (result != null && !hasWords)) {
      body = _Problem(
        text: _failed ? l10n.ocrFailed : l10n.noTextFound,
        onRetake: () => Navigator.of(context).pop(SelectTextOutcome.retake),
      );
    } else if (result == null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(l10n.recognizing),
          ],
        ),
      );
    } else {
      body = Column(
        children: [
          Expanded(
            child: ColoredBox(
              color: Colors.black,
              child: SizedBox.expand(
                child: Padding(
                  // Rand, damit Marker am Bildrand greifbar bleiben.
                  padding: const EdgeInsets.all(12),
                  child: SelectionView(
                    result: result,
                    selection: _selection,
                    showBoxes: _showBoxes,
                    onChanged: (selection) => setState(() => _selection = selection),
                  ),
                ),
              ),
            ),
          ),
          _SelectionPanel(
            text: _selectedText,
            onReset: () => setState(() => _selection = null),
            onContinue: _continue,
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.selectTitle),
        actions: [
          if (hasWords)
            IconButton(
              icon: Icon(_showBoxes ? Icons.grid_off : Icons.grid_on),
              tooltip: _showBoxes ? l10n.hideWordBoxes : l10n.showWordBoxes,
              onPressed: () => setState(() => _showBoxes = !_showBoxes),
            ),
        ],
      ),
      body: body,
    );
  }
}

/// Unterer Bereich: Hinweis oder markierter Text, dazu Zurücksetzen und Weiter.
class _SelectionPanel extends StatelessWidget {
  const _SelectionPanel({required this.text, required this.onReset, required this.onContinue});
  final String text;
  final VoidCallback onReset;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final empty = text.isEmpty;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 104,
              child: SingleChildScrollView(
                // Beim Erweitern der Markierung das Ende im Blick behalten.
                reverse: !empty,
                child: Text(
                  empty ? l10n.selectHint : text,
                  style: empty
                      ? theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant)
                      : quoteStyle(context).copyWith(fontSize: 15, height: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(onPressed: empty ? null : onReset, child: Text(l10n.resetSelection)),
                const Spacer(),
                FilledButton.icon(
                  onPressed: empty ? null : onContinue,
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(l10n.continueLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({required this.text, required this.onRetake});
  final String text;
  final VoidCallback onRetake;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.text_fields, size: 48, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetake,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(context.l10n.cameraTitle),
            ),
          ],
        ),
      ),
    );
  }
}

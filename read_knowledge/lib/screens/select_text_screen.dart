import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/ocr.dart';
import '../theme.dart';
import '../widgets/selection_view.dart';
import 'highlight_form_screen.dart';

/// Wie die Markier-Seite verlassen wurde.
enum SelectTextOutcome { saved, retake }

/// Erkennt den Text im Foto und lässt Anfang und Ende der Passage markieren.
/// Der markierte Text erscheint unten als Vorschau und lässt sich dort schon
/// korrigieren.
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

  /// Text der Vorschau: aus der Markierung erzeugt, vom Nutzer korrigierbar.
  final _preview = TextEditingController();

  @override
  void initState() {
    super.initState();
    _recognize();
  }

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  Future<void> _recognize() async {
    try {
      final result = await recognizeText(widget.imagePath);
      if (mounted) setState(() => _result = result);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Übernimmt eine neue Markierung. Der Vorschautext wird aus ihr neu
  /// erzeugt; Korrekturen am bisherigen Text gelten nur für die alte Markierung.
  void _select(Selection? selection) {
    final previous = _selection;
    final rangeChanged = selection?.start != previous?.start || selection?.end != previous?.end;
    setState(() => _selection = selection);
    if (!rangeChanged) return; // nur der aktive Marker hat gewechselt
    FocusManager.instance.primaryFocus?.unfocus();
    _preview.text = selection == null ? '' : composeText(selection.wordsIn(_result!.words));
  }

  Future<void> _continue() async {
    final navigator = Navigator.of(context);
    final saved = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            HighlightFormScreen(bookId: widget.bookId, initialText: _preview.text.trim()),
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
      body = LayoutBuilder(
        builder: (context, constraints) => Column(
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
                      onChanged: _select,
                    ),
                  ),
                ),
              ),
            ),
            // Bei offener Tastatur kann der Platz knapp werden: Die Vorschau
            // nimmt höchstens die ganze Höhe ein und rollt dann.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight),
              child: SingleChildScrollView(
                child: _SelectionPanel(
                  controller: _preview,
                  hasSelection: _selection != null,
                  onReset: () => _select(null),
                  onContinue: _continue,
                ),
              ),
            ),
          ],
        ),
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

/// Unterer Bereich: Hinweis oder der markierte Text zum Korrigieren, dazu
/// Zurücksetzen und Weiter.
class _SelectionPanel extends StatelessWidget {
  const _SelectionPanel({
    required this.controller,
    required this.hasSelection,
    required this.onReset,
    required this.onContinue,
  });

  final TextEditingController controller;
  final bool hasSelection;
  final VoidCallback onReset;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasSelection)
              TextField(
                controller: controller,
                minLines: 3,
                maxLines: 4,
                style: quoteStyle(context).copyWith(fontSize: 15, height: 1.4),
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.all(12),
                  // Zeigt, dass sich der Text hier schon korrigieren lässt.
                  suffixIcon: Tooltip(
                    message: l10n.edit,
                    child: Icon(Icons.edit_outlined,
                        size: 18, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 88),
                child: Text(
                  l10n.selectHint,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            const SizedBox(height: 12),
            // Weiter ist erst möglich, wenn die Vorschau Text enthält.
            ListenableBuilder(
              listenable: controller,
              builder: (context, _) => Row(
                children: [
                  TextButton(
                    onPressed: hasSelection ? onReset : null,
                    child: Text(l10n.resetSelection),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: controller.text.trim().isEmpty ? null : onContinue,
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(l10n.continueLabel),
                  ),
                ],
              ),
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

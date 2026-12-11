import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../data/app_files.dart';
import '../data/library_store.dart';
import '../data/models.dart';
import '../l10n/l10n.dart';
import '../widgets/book_cover.dart';
import '../widgets/text_menu.dart';

/// Buch von Hand anlegen, wenn die Buchdatenbank es nicht kennt. Gibt das
/// angelegte [Book] zurück.
class ManualBookScreen extends StatefulWidget {
  const ManualBookScreen({super.key, this.initialTitle = ''});
  final String initialTitle;

  @override
  State<ManualBookScreen> createState() => _ManualBookScreenState();
}

class _ManualBookScreenState extends State<ManualBookScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initialTitle);
  final _authors = TextEditingController();
  String? _coverPath;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _authors.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final XFile? picked;
    try {
      picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1000);
    } catch (_) {
      return; // Kein Zugriff auf die Mediathek: Das Buch bleibt ohne Coverfoto.
    }
    if (picked == null) return;
    // Der Picker liefert eine temporäre Datei; das Cover muss dauerhaft bleiben.
    // Gespeichert wird der Pfad relativ zum App-Ordner (siehe resolveAppFile).
    final relative = p.join(coversDirName, 'cover_${DateTime.now().millisecondsSinceEpoch}.jpg');
    final target = File(resolveAppFile(relative));
    await target.parent.create(recursive: true);
    await File(picked.path).copy(target.path);
    if (mounted) setState(() => _coverPath = relative);
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final book = await context.read<LibraryStore>().addBook(Book(
          title: _title.text.trim(),
          authors: _authors.text.trim(),
          coverUrl: _coverPath,
          source: BookSource.manual,
        ));
    if (mounted) Navigator.of(context).pop(book);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.manualTitle)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Center(
              child: SizedBox(
                width: 132,
                child: GestureDetector(
                  onTap: _pickCover,
                  child: ListenableBuilder(
                    listenable: Listenable.merge([_title, _authors]),
                    builder: (context, _) => BookCover(
                      title: _title.text.trim().isEmpty ? l10n.fieldTitle : _title.text.trim(),
                      authors: _authors.text.trim(),
                      coverUrl: _coverPath,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: _pickCover,
                icon: const Icon(Icons.image_outlined),
                label: Text(_coverPath == null ? l10n.chooseCover : l10n.changeCover),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              contextMenuBuilder: menuWithoutScanText,
              controller: _title,
              autofocus: widget.initialTitle.isEmpty,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: l10n.fieldTitle),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? l10n.fieldRequired : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              contextMenuBuilder: menuWithoutScanText,
              controller: _authors,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: l10n.fieldAuthor),
              onFieldSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}

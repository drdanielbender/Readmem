import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'camera_screen.dart';
import 'select_text_screen.dart';

/// Führt durch "Highlight hinzufügen": Seite fotografieren (oder Foto wählen),
/// Passage markieren, Highlight speichern. Das Foto dient nur der Texterkennung
/// und wird danach gelöscht; gespeichert wird allein der Text.
Future<void> captureHighlight(BuildContext context, int bookId) async {
  final navigator = Navigator.of(context);
  while (true) {
    final path = await navigator.push<String>(
      MaterialPageRoute(builder: (_) => const CameraScreen(), fullscreenDialog: true),
    );
    if (path == null) return;
    final outcome = await navigator.push<SelectTextOutcome>(
      MaterialPageRoute(builder: (_) => SelectTextScreen(bookId: bookId, imagePath: path)),
    );
    await _deleteTemporaryPhoto(path);
    if (outcome != SelectTextOutcome.retake) return;
  }
}

/// Löscht das Foto, sofern es eine Arbeitskopie im temporären Ordner der App
/// ist. Kamera und Foto-Auswahl legen ihre Dateien dort ab; die Originale in
/// der Mediathek des Nutzers bleiben unberührt.
Future<void> _deleteTemporaryPhoto(String path) async {
  try {
    final file = File(path);
    if (!await file.exists()) return;
    // Symbolische Links auflösen (iOS: /var -> /private/var), sonst schlägt der
    // Pfadvergleich fehl. Je nach Plattform und Plugin liegt die Kopie im
    // Cache-Ordner der App oder im temporären Ordner des Systems.
    final resolved = await file.resolveSymbolicLinks();
    final roots = [await getTemporaryDirectory(), Directory.systemTemp];
    for (final root in roots) {
      if (p.isWithin(await root.resolveSymbolicLinks(), resolved)) {
        await file.delete();
        return;
      }
    }
  } catch (_) {
    // Aufräumen ist nicht kritisch; das System leert den Ordner ohnehin.
  }
}

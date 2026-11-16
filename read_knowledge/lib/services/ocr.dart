// Texterkennung auf dem Gerät. Übernommen aus der getesteten Flutter-Testversion.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Ein erkanntes Wort mit Rahmen in Bildkoordinaten (Pixel des aufrechten Fotos).
class Word {
  const Word(this.text, this.box, this.line);
  final String text;
  final Rect box;

  /// Laufende Nummer der Textzeile, zu der das Wort gehört.
  final int line;
}

class OcrResult {
  const OcrResult({required this.path, required this.imageSize, required this.words});
  final String path;
  final Size imageSize;
  final List<Word> words;
}

/// Erkennt den Text im Foto unter [path] mit ML Kit (lateinische Schrift).
/// Läuft vollständig auf dem Gerät; weder Foto noch Text werden übertragen.
Future<OcrResult> recognizeText(String path) async {
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final RecognizedText recognized;
  try {
    recognized = await recognizer.processImage(InputImage.fromFilePath(path));
  } finally {
    await recognizer.close();
  }

  // Bildgröße des aufrechten Fotos (EXIF-Drehung wird beim Dekodieren angewandt).
  final image = await decodeImageFromList(await File(path).readAsBytes());
  final imageSize = Size(image.width.toDouble(), image.height.toDouble());
  image.dispose();

  // ML Kit liefert die Rahmen auf iOS im ungedrehten Sensorbild. Angezeigt wird
  // das Foto aufrecht, also werden die Rahmen anhand der EXIF-Ausrichtung umgerechnet.
  final orientation = Platform.isIOS ? await readExifOrientation(path) : 1;
  final words = <Word>[];
  var lineIndex = 0;
  for (final block in recognized.blocks) {
    for (final line in block.lines) {
      for (final element in line.elements) {
        words.add(Word(
          element.text,
          toUprightRect(element.boundingBox, orientation, imageSize),
          lineIndex,
        ));
      }
      lineIndex++;
    }
  }
  return OcrResult(path: path, imageSize: imageSize, words: words);
}

/// Setzt markierte Wörter zu Fließtext zusammen. Ein am Zeilenende getrenntes
/// Wort ("Texterken-" / "nung") wird wieder verbunden, wenn die nächste Zeile
/// klein weitergeht; "Hals-Nasen-" / "Ohren" behält seinen Bindestrich.
String composeText(List<Word> words) {
  final buffer = StringBuffer();
  for (var i = 0; i < words.length; i++) {
    final text = words[i].text;
    final next = i + 1 < words.length ? words[i + 1] : null;
    final lineBreakAfter = next != null && next.line != words[i].line;
    final hyphenated = lineBreakAfter &&
        text.length > 1 &&
        text.endsWith('-') &&
        _isLetter(text[text.length - 2]) &&
        _startsLowercase(next.text);
    if (hyphenated) {
      buffer.write(text.substring(0, text.length - 1));
    } else {
      buffer.write(text);
      if (next != null) buffer.write(' ');
    }
  }
  return buffer.toString();
}

bool _isLetter(String char) => char.toLowerCase() != char.toUpperCase();

bool _startsLowercase(String text) {
  if (text.isEmpty) return false;
  final first = text[0];
  return _isLetter(first) && first == first.toLowerCase();
}

/// Liest die EXIF-Ausrichtung (1-8) aus einer JPEG-Datei; 1, wenn keine vorhanden ist.
Future<int> readExifOrientation(String path) async {
  final file = await File(path).open();
  try {
    return parseExifOrientation(await file.read(256 * 1024));
  } catch (_) {
    return 1;
  } finally {
    await file.close();
  }
}

int parseExifOrientation(Uint8List b) {
  if (b.length < 4 || b[0] != 0xFF || b[1] != 0xD8) return 1; // kein JPEG
  var i = 2;
  while (i + 4 <= b.length) {
    if (b[i] != 0xFF) return 1;
    final marker = b[i + 1];
    if (marker == 0xDA || marker == 0xD9) return 1; // Bilddaten erreicht
    final length = (b[i + 2] << 8) | b[i + 3];
    final isExif = marker == 0xE1 &&
        i + 10 <= b.length &&
        b[i + 4] == 0x45 && // "Exif\0\0"
        b[i + 5] == 0x78 &&
        b[i + 6] == 0x69 &&
        b[i + 7] == 0x66 &&
        b[i + 8] == 0 &&
        b[i + 9] == 0;
    if (isExif) {
      final tiff = i + 10;
      if (tiff + 8 > b.length) return 1;
      final little = b[tiff] == 0x49;
      int u16(int o) => little ? b[o] | (b[o + 1] << 8) : (b[o] << 8) | b[o + 1];
      int u32(int o) => little
          ? b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24)
          : (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];
      final ifd = tiff + u32(tiff + 4);
      if (ifd + 2 > b.length) return 1;
      final count = u16(ifd);
      for (var k = 0; k < count; k++) {
        final entry = ifd + 2 + k * 12;
        if (entry + 12 > b.length) return 1;
        if (u16(entry) == 0x0112) {
          final value = u16(entry + 8);
          return value >= 1 && value <= 8 ? value : 1;
        }
      }
      return 1;
    }
    i += 2 + length;
  }
  return 1;
}

/// Rechnet einen Rahmen aus dem ungedrehten Bild ins aufrechte Bild um.
/// [upright] ist die Größe des aufrechten Bildes.
Rect toUprightRect(Rect r, int orientation, Size upright) {
  final w = upright.width;
  final h = upright.height;
  Offset map(double x, double y) {
    switch (orientation) {
      case 2:
        return Offset(w - x, y);
      case 3:
        return Offset(w - x, h - y);
      case 4:
        return Offset(x, h - y);
      case 5:
        return Offset(y, x);
      case 6:
        return Offset(w - y, x);
      case 7:
        return Offset(w - y, h - x);
      case 8:
        return Offset(y, h - x);
      default:
        return Offset(x, y);
    }
  }

  return Rect.fromPoints(map(r.left, r.top), map(r.right, r.bottom));
}

import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:read_knowledge/services/ocr.dart';

Uint8List jpegWithOrientation(int orientation, {bool little = true}) {
  final tiff = little
      ? [0x49, 0x49, 0x2A, 0x00, 8, 0, 0, 0, 1, 0, 0x12, 0x01, 3, 0, 1, 0, 0, 0, orientation, 0, 0, 0, 0, 0, 0, 0]
      : [0x4D, 0x4D, 0x00, 0x2A, 0, 0, 0, 8, 0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, orientation, 0, 0, 0, 0, 0, 0];
  final exif = [0x45, 0x78, 0x69, 0x66, 0, 0, ...tiff];
  final len = exif.length + 2;
  return Uint8List.fromList([
    0xFF, 0xD8,
    0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00, // APP0 davor
    0xFF, 0xE1, len >> 8, len & 0xFF, ...exif,
    0xFF, 0xDA, 0x00, 0x02,
  ]);
}

void main() {
  test('EXIF-Ausrichtung wird gelesen', () {
    for (var o = 1; o <= 8; o++) {
      expect(parseExifOrientation(jpegWithOrientation(o)), o);
      expect(parseExifOrientation(jpegWithOrientation(o, little: false)), o);
    }
    expect(parseExifOrientation(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47])), 1);
    expect(parseExifOrientation(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xDA, 0, 2])), 1);
  });

  test('Hochformat-Foto (Ausrichtung 6): Rahmen landen aufrecht', () {
    // Rohbild 4032x3024, aufrecht 3024x4032.
    const upright = Size(3024, 4032);
    // Wort oben links im aufrechten Bild liegt roh unten links.
    final r = toUprightRect(const Rect.fromLTRB(100, 2800, 140, 3000), 6, upright);
    expect(r, const Rect.fromLTRB(24, 100, 224, 140));
    // Leserichtung: roh nach oben (y sinkt) bedeutet aufrecht nach rechts.
    final next = toUprightRect(const Rect.fromLTRB(100, 2500, 140, 2700), 6, upright);
    expect(next.left > r.left, true);
    expect(next.top, r.top);
  });

  test('Andere Ausrichtungen', () {
    const upright = Size(400, 300);
    const r = Rect.fromLTRB(10, 20, 50, 40);
    expect(toUprightRect(r, 1, upright), r);
    expect(toUprightRect(r, 3, upright), const Rect.fromLTRB(350, 260, 390, 280));
    // Ausrichtung 8: Rohbild 300x400, aufrecht 400x300.
    expect(toUprightRect(r, 8, upright), const Rect.fromLTRB(20, 250, 40, 290));
  });
}

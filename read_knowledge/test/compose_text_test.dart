import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:read_knowledge/services/ocr.dart';

/// Baut Wörter aus Zeilen; jede Zeile ist eine Liste von Wörtern.
List<Word> lines(List<List<String>> lines) => [
      for (var l = 0; l < lines.length; l++)
        for (final text in lines[l]) Word(text, Rect.zero, l),
    ];

void main() {
  test('Wörter werden mit Leerzeichen verbunden', () {
    expect(composeText(lines([['Der', 'erste'], ['Satz.']])), 'Der erste Satz.');
  });

  test('Silbentrennung am Zeilenende wird aufgehoben', () {
    expect(
      composeText(lines([['Die', 'Texterken-'], ['nung', 'läuft.']])),
      'Die Texterkennung läuft.',
    );
  });

  test('Trennung vor Umlaut', () {
    expect(composeText(lines([['ver-'], ['ändert']])), 'verändert');
  });

  test('Bindestrich vor Großbuchstabe bleibt', () {
    expect(composeText(lines([['Hals-Nasen-'], ['Ohren-Arzt']])), 'Hals-Nasen- Ohren-Arzt');
  });

  test('Bindestrich mitten in der Zeile bleibt', () {
    expect(composeText(lines([['E-', 'und', 'U-Musik']])), 'E- und U-Musik');
  });

  test('Gedankenstrich am Zeilenende bleibt', () {
    expect(composeText(lines([['ja', '-'], ['aber']])), 'ja - aber');
  });

  test('Leere Auswahl', () {
    expect(composeText(const []), '');
  });
}

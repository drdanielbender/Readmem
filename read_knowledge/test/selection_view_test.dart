import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:read_knowledge/services/ocr.dart';
import 'package:read_knowledge/widgets/selection_view.dart';

/// Ein 1x1-PNG, damit die Ansicht eine echte Bilddatei laden kann.
const _png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

void main() {
  group('Lage der Lupe', () {
    const area = Rect.fromLTWH(0, 0, 360, 500);
    final half = magnifierSize.height / 2;

    test('steht über dem Finger', () {
      final center = magnifierCenter(const Offset(180, 300), area);
      expect(center.dx, 180);
      expect(center.dy + half, lessThan(300), reason: 'Unterkante liegt über dem Finger');
    });

    test('bleibt am seitlichen Rand im Bild', () {
      expect(magnifierCenter(const Offset(4, 300), area).dx, magnifierSize.width / 2);
      expect(magnifierCenter(const Offset(356, 300), area).dx, 360 - magnifierSize.width / 2);
    });

    test('weicht oben zur Seite aus, weg vom näheren Rand', () {
      final left = magnifierCenter(const Offset(60, 20), area);
      expect(left.dx - magnifierSize.width / 2, greaterThan(60), reason: 'rechts vom Finger');
      expect(left.dy - half, greaterThanOrEqualTo(0));

      final right = magnifierCenter(const Offset(300, 20), area);
      expect(right.dx + magnifierSize.width / 2, lessThan(300), reason: 'links vom Finger');
    });

    test('auch bei zu wenig Platz bleibt die Lage endlich', () {
      final center = magnifierCenter(const Offset(10, 10), const Rect.fromLTWH(0, 0, 100, 40));
      expect(center, const Offset(50, 20));
    });
  });

  testWidgets('Lupe erscheint nur während des Ziehens und folgt dem aktiven Marker',
      (tester) async {
    final dir = Directory.systemTemp.createTempSync('rk_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final image = File('${dir.path}/page.png')..writeAsBytesSync(base64Decode(_png));

    // Vier Wörter in zwei Zeilen auf einem 400x400 großen "Foto".
    final result = OcrResult(
      path: image.path,
      imageSize: const Size(400, 400),
      words: const [
        Word('eins', Rect.fromLTWH(40, 200, 80, 30), 0),
        Word('zwei', Rect.fromLTWH(160, 200, 80, 30), 0),
        Word('drei', Rect.fromLTWH(40, 280, 80, 30), 1),
        Word('vier', Rect.fromLTWH(160, 280, 80, 30), 1),
      ],
    );
    Selection? selection;
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 400,
          child: StatefulBuilder(
            builder: (context, setState) => SelectionView(
              result: result,
              selection: selection,
              onChanged: (s) => setState(() => selection = s),
            ),
          ),
        ),
      ),
    ));
    final origin = tester.getTopLeft(find.byType(SelectionView));

    // Tippen markiert ein Wort, ohne Lupe.
    await tester.tapAt(origin + const Offset(80, 215));
    await tester.pump();
    expect(selection, const Selection(0, 0));
    expect(find.byType(RawMagnifier), findsNothing);

    // Endmarker greifen (rechts am Wort "eins") und zu "vier" ziehen.
    final gesture = await tester.startGesture(origin + const Offset(120, 235));
    await gesture.moveBy(const Offset(30, 30));
    await gesture.moveBy(const Offset(60, 40));
    await tester.pump();
    expect(selection, const Selection(0, 3));
    expect(find.byType(RawMagnifier), findsOneWidget);

    // Die Lupe zeigt die rechte Kante des Endworts: Brennpunkt (240, 295).
    final magnifier = tester.widget<RawMagnifier>(find.byType(RawMagnifier));
    final center = tester.getCenter(find.byType(RawMagnifier)) - origin;
    expect(center + magnifier.focalPointOffset, const Offset(240, 295));
    expect(magnifier.magnificationScale, magnifierScale);

    await gesture.up();
    await tester.pump();
    expect(find.byType(RawMagnifier), findsNothing);
    expect(selection, const Selection(0, 3));
  });

  /// Gemeinsamer Aufbau: Vier Wörter, wie oben, auf einem 400x400 großen "Foto".
  Future<void> pumpView(
    WidgetTester tester, {
    required Selection? initial,
    required ValueChanged<Selection> onChanged,
    bool locked = false,
    VoidCallback? onLockedTouch,
  }) async {
    final dir = Directory.systemTemp.createTempSync('rk_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final image = File('${dir.path}/page.png')..writeAsBytesSync(base64Decode(_png));
    final result = OcrResult(
      path: image.path,
      imageSize: const Size(400, 400),
      words: const [
        Word('eins', Rect.fromLTWH(40, 200, 80, 30), 0),
        Word('zwei', Rect.fromLTWH(160, 200, 80, 30), 0),
        Word('drei', Rect.fromLTWH(40, 280, 80, 30), 1),
        Word('vier', Rect.fromLTWH(160, 280, 80, 30), 1),
      ],
    );
    var selection = initial;
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 400,
          child: StatefulBuilder(
            builder: (context, setState) => SelectionView(
              result: result,
              selection: selection,
              onChanged: (s) {
                onChanged(s);
                setState(() => selection = s);
              },
              locked: locked,
              onLockedTouch: onLockedTouch,
            ),
          ),
        ),
      ),
    ));
  }

  testWidgets('Ziehen nahe am Anfangsmarker versetzt ihn, der Endmarker bleibt',
      (tester) async {
    final changes = <Selection>[];
    await pumpView(tester, initial: const Selection(0, 3), onChanged: changes.add);
    final origin = tester.getTopLeft(find.byType(SelectionView));

    // Der Druckpunkt liegt rund 36 Punkte vom Anfangsmarker, also außerhalb des
    // Fangradius zum Antippen. Bisher hätte er eine neue Markierung begonnen.
    final gesture = await tester.startGesture(origin + const Offset(60, 260));
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(70, 0));
    await gesture.up();
    await tester.pump();

    // Der Anfangsmarker wandert zu "zwei"; der Endmarker auf "vier" bleibt.
    expect(changes, isNotEmpty);
    expect(changes.last, const Selection(1, 3, endActive: false));
    expect(changes.every((s) => s.end == 3), isTrue);
  });

  testWidgets('gesperrte Ansicht: Tippen und Ziehen ändern die Markierung nicht',
      (tester) async {
    final changes = <Selection>[];
    var lockedTouches = 0;
    await pumpView(
      tester,
      initial: const Selection(0, 0),
      onChanged: changes.add,
      locked: true,
      onLockedTouch: () => lockedTouches++,
    );
    final origin = tester.getTopLeft(find.byType(SelectionView));

    await tester.tapAt(origin + const Offset(80, 295));
    await tester.pump();
    expect(lockedTouches, 1);

    final gesture = await tester.startGesture(origin + const Offset(80, 295));
    await gesture.moveBy(const Offset(100, 0));
    await gesture.up();
    await tester.pump();

    expect(changes, isEmpty);
    expect(lockedTouches, 2);
    expect(find.byType(RawMagnifier), findsNothing);
  });
}

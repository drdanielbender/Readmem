import 'package:flutter_test/flutter_test.dart';
import 'package:read_knowledge/widgets/selection_view.dart';

void main() {
  test('Zweites Tippen setzt das Ende', () {
    expect(const Selection(5, 5).moveActive(9), const Selection(5, 9));
  });

  test('Endmarker vor den Anfang: Rollen tauschen', () {
    expect(
      const Selection(5, 9).moveActive(2),
      const Selection(2, 5, endActive: false),
    );
  });

  test('Anfangsmarker bewegen und über das Ende hinaus', () {
    const s = Selection(5, 9, endActive: false);
    expect(s.moveActive(3), const Selection(3, 9, endActive: false));
    expect(s.moveActive(12), const Selection(9, 12, endActive: true));
  });

  test('Marker aktivieren ändert den Bereich nicht', () {
    expect(
      const Selection(5, 9).activate(end: false),
      const Selection(5, 9, endActive: false),
    );
  });
}

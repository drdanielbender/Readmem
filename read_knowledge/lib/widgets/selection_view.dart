// Markieren von Anfang und Ende einer Passage auf dem Foto.
// Gesten und Zeichnung stammen aus der getesteten Flutter-Testversion.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/ocr.dart';
import '../theme.dart';

/// Markierter Bereich: Wortindizes [start] bis [end] (einschließlich), dazu welcher
/// der beiden Marker gerade aktiv ist, also vom nächsten Tippen oder Ziehen bewegt wird.
class Selection {
  const Selection(this.start, this.end, {this.endActive = true});
  final int start;
  final int end;
  final bool endActive;

  /// Setzt den aktiven Marker auf [index]. Wandert er am anderen Marker vorbei,
  /// tauschen die beiden die Rollen.
  Selection moveActive(int index) {
    if (endActive) {
      return index < start
          ? Selection(index, start, endActive: false)
          : Selection(start, index, endActive: true);
    }
    return index > end
        ? Selection(end, index, endActive: true)
        : Selection(index, end, endActive: false);
  }

  Selection activate({required bool end}) => Selection(start, this.end, endActive: end);

  /// Die markierten Wörter aus [words].
  List<Word> wordsIn(List<Word> words) => words.sublist(start, end + 1);

  @override
  bool operator ==(Object other) =>
      other is Selection &&
      other.start == start &&
      other.end == end &&
      other.endActive == endActive;

  @override
  int get hashCode => Object.hash(start, end, endActive);
}

/// Größe und Vergrößerung der Lupe, die beim Ziehen eines Markers erscheint.
const magnifierSize = Size(156, 88);
const magnifierScale = 2.5;

/// Mittelpunkt der Lupe für den Punkt [focus], den sie vergrößert zeigen soll
/// (dort liegt der Finger). Die Lupe steht über dem Finger; fehlt oben der
/// Platz, weicht sie zur Seite aus, weg vom näheren Rand. Sie bleibt immer
/// innerhalb von [area].
Offset magnifierCenter(Offset focus, Rect area) {
  const gap = 36.0; // Abstand zwischen Lupe und Finger
  final halfWidth = magnifierSize.width / 2;
  final halfHeight = magnifierSize.height / 2;
  double clampX(double x) => area.width < magnifierSize.width
      ? area.center.dx
      : x.clamp(area.left + halfWidth, area.right - halfWidth);
  double clampY(double y) => area.height < magnifierSize.height
      ? area.center.dy
      : y.clamp(area.top + halfHeight, area.bottom - halfHeight);

  final above = focus.dy - gap - halfHeight;
  if (above - halfHeight >= area.top) return Offset(clampX(focus.dx), above);
  final side = focus.dx > area.center.dx ? -1 : 1;
  return Offset(clampX(focus.dx + side * (halfWidth + gap)), clampY(focus.dy));
}

/// Zeigt das Foto und lässt per Tippen oder Ziehen einen Wortbereich markieren.
/// Beim Ziehen zeigt eine Lupe die Stelle unter dem Finger vergrößert.
/// Die Markierung selbst gehört dem Aufrufer ([selection], [onChanged]).
class SelectionView extends StatefulWidget {
  const SelectionView({
    super.key,
    required this.result,
    required this.selection,
    required this.onChanged,
    this.showBoxes = false,
    this.locked = false,
    this.onLockedTouch,
  });

  final OcrResult result;
  final Selection? selection;
  final ValueChanged<Selection> onChanged;

  /// Rahmen aller erkannten Wörter einblenden.
  final bool showBoxes;

  /// Gesperrt: Tippen und Ziehen ändern die Markierung nicht. Die Berührung
  /// ruft stattdessen [onLockedTouch] auf, etwa um eine Textbearbeitung zu beenden.
  final bool locked;
  final VoidCallback? onLockedTouch;

  @override
  State<SelectionView> createState() => _SelectionViewState();
}

class _SelectionViewState extends State<SelectionView> {
  static const double _knobGap = 9; // Abstand des Markerknopfs von der Textzeile
  static const double _handleReach = 30; // Fangradius eines Markers in Bildschirmpunkten

  bool _dragging = false;
  Offset _grabOffset = Offset.zero; // vom Finger zur Mitte des bewegten Worts
  Offset? _downPosition;
  bool _touchLocked = false; // Stand bei Berührungsbeginn; s. [SelectionView.locked]

  /// Markierung während des Ziehens. Sie liegt hier, nicht allein im Elternteil,
  /// weil das Elternteil erst im nächsten Bild neu baut: Zwischen zwei Berührungs-
  /// ereignissen wäre sonst die alte Markierung die Grundlage der Rechnung.
  Selection? _drag;

  List<Word> get _words => widget.result.words;

  /// Index des Worts, das dem Punkt (Bildkoordinaten) am nächsten liegt.
  int? _nearestWord(Offset point, {double? maxDistance}) {
    int? best;
    var bestDistance = double.infinity;
    for (var i = 0; i < _words.length; i++) {
      final box = _words[i].box;
      final dx = math.max(math.max(box.left - point.dx, point.dx - box.right), 0.0);
      final dy = math.max(math.max(box.top - point.dy, point.dy - box.bottom), 0.0);
      final distance = math.sqrt(dx * dx + dy * dy);
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    if (maxDistance != null && bestDistance > maxDistance) return null;
    return best;
  }

  /// Abstand des Punktes (Bildschirmpunkte im Foto) zu Anfangs- und Endmarker.
  ({double start, double end}) _handleDistances(Offset local, double scale, Selection selection) {
    final startBox = _words[selection.start].box;
    final endBox = _words[selection.end].box;
    double distanceTo(double x, double top, double bottom, double knobY) {
      final onLine = Offset(x, local.dy.clamp(top, bottom));
      return math.min((local - onLine).distance, (local - Offset(x, knobY)).distance);
    }

    return (
      start: distanceTo(
        startBox.left * scale,
        startBox.top * scale,
        startBox.bottom * scale,
        startBox.top * scale - _knobGap,
      ),
      end: distanceTo(
        endBox.right * scale,
        endBox.top * scale,
        endBox.bottom * scale,
        endBox.bottom * scale + _knobGap,
      ),
    );
  }

  /// Trifft der Punkt einen Marker (zum Antippen)?
  /// Rückgabe: true = Endmarker, false = Anfangsmarker, null = keiner.
  bool? _hitHandle(Offset local, double scale) {
    final selection = widget.selection;
    if (selection == null) return null;
    final d = _handleDistances(local, scale, selection);
    if (math.min(d.start, d.end) > _handleReach) return null;
    return d.end <= d.start;
  }

  void _onTap(Offset local, double scale) {
    final selection = widget.selection;
    final handle = _hitHandle(local, scale);
    if (handle != null) {
      widget.onChanged(selection!.activate(end: handle));
      return;
    }
    final index = _nearestWord(local / scale, maxDistance: 24 / scale);
    if (index == null) return;
    widget.onChanged(selection == null ? Selection(index, index) : selection.moveActive(index));
  }

  void _onDragStart(Offset local, double scale) {
    final down = _downPosition ?? local;
    final current = widget.selection;
    if (current != null) {
      // Bei bestehender Markierung greift der Griff immer den näheren Marker,
      // auch wenn der Finger ihn knapp verfehlt. Sonst begänne eine neue
      // Markierung am Griffpunkt und der Endmarker wanderte mit.
      final d = _handleDistances(down, scale, current);
      final selection = current.activate(end: d.end <= d.start);
      // Marker greifen: Die Markierung folgt dem Finger mit festem Versatz,
      // damit der Finger das Wort nicht verdecken muss.
      final box = _words[selection.endActive ? selection.end : selection.start].box;
      _grabOffset = box.center * scale - down;
      _drag = selection;
      setState(() => _dragging = true);
      widget.onChanged(selection);
      return;
    }
    final index = _nearestWord(down / scale);
    if (index == null) return;
    _grabOffset = Offset.zero;
    _drag = Selection(index, index);
    setState(() => _dragging = true);
    widget.onChanged(_drag!);
  }

  /// Berührung bei gesperrter Ansicht: Die Markierung bleibt unverändert.
  void _lockedTouch() => widget.onLockedTouch?.call();

  void _onDragEnd() {
    _drag = null;
    if (_dragging) setState(() => _dragging = false);
  }

  /// Die Lupe über dem aktiven Marker, solange gezogen wird. [area] ist der
  /// verfügbare Platz in den Koordinaten des Fotos auf dem Bildschirm.
  Widget? _magnifier(double scale, Rect area) {
    final selection = widget.selection;
    if (!_dragging || selection == null) return null;
    final box = _words[selection.endActive ? selection.end : selection.start].box;
    // Vergrößert wird die Kante des Worts, an der der aktive Marker sitzt.
    final focus = Offset(
      (selection.endActive ? box.right : box.left) * scale,
      box.center.dy * scale,
    );
    final center = magnifierCenter(focus, area);
    return Positioned(
      left: center.dx - magnifierSize.width / 2,
      top: center.dy - magnifierSize.height / 2,
      child: IgnorePointer(
        child: RawMagnifier(
          size: magnifierSize,
          magnificationScale: magnifierScale,
          focalPointOffset: focus - center,
          clipBehavior: Clip.antiAlias,
          decoration: const MagnifierDecoration(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(20)),
              side: BorderSide(color: Colors.white, width: 2),
            ),
            shadows: [BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 4))],
          ),
        ),
      ),
    );
  }

  void _onDragUpdate(Offset local, double scale) {
    final selection = _drag;
    if (!_dragging || selection == null) return;
    final index = _nearestWord((local + _grabOffset) / scale);
    if (index == null) return;
    final moved = selection.moveActive(index);
    if (moved == selection) return;
    _drag = moved;
    widget.onChanged(moved);
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(
          constraints.maxWidth / result.imageSize.width,
          constraints.maxHeight / result.imageSize.height,
        );
        // Kein Platz (etwa hinter der Tastatur): nichts zeichnen.
        if (scale <= 0 || !scale.isFinite) return const SizedBox.shrink();
        final size = result.imageSize * scale;
        // Der gesamte verfügbare Platz, gemessen vom linken oberen Eck des Fotos.
        final area = Rect.fromLTWH(
          -(constraints.maxWidth - size.width) / 2,
          -(constraints.maxHeight - size.height) / 2,
          constraints.maxWidth,
          constraints.maxHeight,
        );
        return Center(
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Der Sperrzustand wird beim Niederdrücken festgehalten: Eine
              // Textbearbeitung nimmt den Fokus beim Antippen schon vorher weg.
              onTapDown: (_) => _touchLocked = widget.locked,
              onTapUp: (d) => _touchLocked ? _lockedTouch() : _onTap(d.localPosition, scale),
              onPanDown: (d) {
                _downPosition = d.localPosition;
                _touchLocked = widget.locked;
              },
              onPanStart: (d) =>
                  _touchLocked ? _lockedTouch() : _onDragStart(d.localPosition, scale),
              onPanUpdate: (d) => _onDragUpdate(d.localPosition, scale),
              onPanEnd: (_) => _onDragEnd(),
              onPanCancel: _onDragEnd,
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  Image.file(File(result.path), fit: BoxFit.fill),
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: SelectionPainter(
                        words: _words,
                        scale: scale,
                        selection: widget.selection,
                        showBoxes: widget.showBoxes,
                        knobGap: _knobGap,
                      ),
                    ),
                  ),
                  ?_magnifier(scale, area),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Zeichnet die Markierung als Textmarker-Streifen je Zeile sowie die beiden Marker.
class SelectionPainter extends CustomPainter {
  SelectionPainter({
    required this.words,
    required this.scale,
    required this.selection,
    required this.showBoxes,
    required this.knobGap,
  });

  final List<Word> words;
  final double scale;
  final Selection? selection;
  final bool showBoxes;
  final double knobGap;

  static const _accent = highlightColor;

  Rect _scaled(Rect box) => Rect.fromLTRB(
        box.left * scale,
        box.top * scale,
        box.right * scale,
        box.bottom * scale,
      );

  @override
  void paint(Canvas canvas, Size size) {
    if (showBoxes) {
      final outline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = const Color(0x802962FF);
      for (final word in words) {
        canvas.drawRect(_scaled(word.box), outline);
      }
    }

    final selection = this.selection;
    if (selection == null) return;

    // Ein durchgehender Streifen je Textzeile statt einzelner Wortkästen.
    final marker = Paint()..color = highlightColor.withValues(alpha: 0.3);
    Rect? band;
    int? bandLine;
    void flush() {
      final rect = band;
      if (rect != null) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.inflate(1), const Radius.circular(2)),
          marker,
        );
      }
    }

    for (var i = selection.start; i <= selection.end; i++) {
      final rect = _scaled(words[i].box);
      final current = band;
      if (words[i].line == bandLine && current != null) {
        band = current.expandToInclude(rect);
      } else {
        flush();
        band = rect;
        bandLine = words[i].line;
      }
    }
    flush();

    final startBox = _scaled(words[selection.start].box);
    final endBox = _scaled(words[selection.end].box);
    _drawHandle(canvas, startBox.left, startBox.top, startBox.bottom,
        startBox.top - knobGap, !selection.endActive);
    _drawHandle(canvas, endBox.right, endBox.top, endBox.bottom,
        endBox.bottom + knobGap, selection.endActive);
  }

  void _drawHandle(
      Canvas canvas, double x, double top, double bottom, double knobY, bool active) {
    final line = Paint()
      ..color = _accent
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, math.min(top, knobY)), Offset(x, math.max(bottom, knobY)), line);
    final center = Offset(x, knobY);
    final radius = active ? 8.0 : 6.0;
    canvas.drawCircle(center, radius + 1.5, Paint()..color = Colors.white);
    canvas.drawCircle(center, radius, Paint()..color = _accent);
    if (!active) {
      canvas.drawCircle(center, radius - 2.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(SelectionPainter old) =>
      old.words != words ||
      old.scale != scale ||
      old.selection != selection ||
      old.showBoxes != showBoxes;
}

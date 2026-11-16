// Wegwerf-Testversion: Foto -> Texterkennung auf dem Gerät -> Wörter markieren.
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const HighlightTestApp());
}

class HighlightTestApp extends StatelessWidget {
  const HighlightTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Highlight-Test (Flutter)',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const HomeScreen(),
    );
  }
}

/// Ein erkanntes Wort mit Rahmen in Bildkoordinaten (Pixel des aufrechten Fotos).
class Word {
  const Word(this.text, this.box, this.line);
  final String text;
  final Rect box;

  /// Laufende Nummer der Textzeile, zu der das Wort gehört.
  final int line;
}

class OcrResult {
  const OcrResult({
    required this.path,
    required this.imageSize,
    required this.words,
    required this.ocrMs,
    this.captureMs,
  });
  final String path;
  final Size imageSize;
  final List<Word> words;
  final int ocrMs;
  final int? captureMs;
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  OcrResult? _result;
  bool _busy = false;
  String? _error;

  Future<void> _takePhoto() async {
    final capture = await Navigator.of(context).push<({String path, int ms})>(
      MaterialPageRoute(builder: (_) => const CameraScreen()),
    );
    if (capture != null) await _recognize(capture.path, captureMs: capture.ms);
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file != null) await _recognize(file.path);
    } catch (e) {
      setState(() => _error = 'Mediathek: $e');
    }
  }

  Future<void> _recognize(String path, {int? captureMs}) async {
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final stopwatch = Stopwatch()..start();
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final recognized =
          await recognizer.processImage(InputImage.fromFilePath(path));
      await recognizer.close();
      final ocrMs = stopwatch.elapsedMilliseconds;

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
      if (!mounted) return;
      setState(() {
        _result = OcrResult(
          path: path,
          imageSize: imageSize,
          words: words,
          ocrMs: ocrMs,
          captureMs: captureMs,
        );
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Texterkennung: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Highlight-Test (Flutter)')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _takePhoto,
                      icon: const Icon(Icons.photo_camera),
                      label: const Text('Foto aufnehmen'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _pickPhoto,
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Mediathek'),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            Expanded(
              child: _busy
                  ? const Center(child: CircularProgressIndicator())
                  : result == null
                      ? const Center(
                          child: Text('Foto aufnehmen oder aus der Mediathek wählen.'),
                        )
                      : SelectionView(key: ValueKey(result), result: result),
            ),
          ],
        ),
      ),
    );
  }
}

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

  Selection activate({required bool end}) =>
      Selection(start, this.end, endActive: end);

  @override
  bool operator ==(Object other) =>
      other is Selection &&
      other.start == start &&
      other.end == end &&
      other.endActive == endActive;

  @override
  int get hashCode => Object.hash(start, end, endActive);
}

/// Foto, Markieren per Tippen oder Ziehen mit Anfangs- und Endmarker, markierter Text.
class SelectionView extends StatefulWidget {
  const SelectionView({super.key, required this.result});
  final OcrResult result;

  @override
  State<SelectionView> createState() => _SelectionViewState();
}

class _SelectionViewState extends State<SelectionView> {
  static const double _knobGap = 9; // Abstand des Markerknopfs von der Textzeile
  static const double _handleReach = 30; // Fangradius eines Markers in Bildschirmpunkten

  Selection? _selection;
  bool _showBoxes = false;
  bool _dragging = false;
  Offset _grabOffset = Offset.zero; // vom Finger zur Mitte des bewegten Worts
  Offset? _downPosition;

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

  /// Trifft der Punkt (Bildschirmkoordinaten im Foto) einen Marker?
  /// Rückgabe: true = Endmarker, false = Anfangsmarker, null = keiner.
  bool? _hitHandle(Offset local, double scale) {
    final selection = _selection;
    if (selection == null) return null;
    final startBox = _words[selection.start].box;
    final endBox = _words[selection.end].box;
    double distanceTo(double x, double top, double bottom, double knobY) {
      final onLine = Offset(x, local.dy.clamp(top, bottom));
      return math.min((local - onLine).distance, (local - Offset(x, knobY)).distance);
    }

    final toStart = distanceTo(
      startBox.left * scale,
      startBox.top * scale,
      startBox.bottom * scale,
      startBox.top * scale - _knobGap,
    );
    final toEnd = distanceTo(
      endBox.right * scale,
      endBox.top * scale,
      endBox.bottom * scale,
      endBox.bottom * scale + _knobGap,
    );
    if (math.min(toStart, toEnd) > _handleReach) return null;
    return toEnd <= toStart;
  }

  void _onTap(Offset local, double scale) {
    final handle = _hitHandle(local, scale);
    if (handle != null) {
      setState(() => _selection = _selection!.activate(end: handle));
      return;
    }
    final index = _nearestWord(local / scale, maxDistance: 24 / scale);
    if (index == null) return;
    setState(() {
      _selection = _selection == null
          ? Selection(index, index)
          : _selection!.moveActive(index);
    });
  }

  void _onDragStart(Offset local, double scale) {
    final down = _downPosition ?? local;
    final handle = _hitHandle(down, scale);
    if (handle != null) {
      // Marker greifen: Die Markierung folgt dem Finger mit festem Versatz,
      // damit der Finger das Wort nicht verdecken muss.
      final selection = _selection!.activate(end: handle);
      final box = _words[handle ? selection.end : selection.start].box;
      setState(() {
        _selection = selection;
        _grabOffset = box.center * scale - down;
        _dragging = true;
      });
      return;
    }
    final index = _nearestWord(down / scale);
    if (index == null) return;
    setState(() {
      _selection = Selection(index, index);
      _grabOffset = Offset.zero;
      _dragging = true;
    });
  }

  void _onDragUpdate(Offset local, double scale) {
    final selection = _selection;
    if (!_dragging || selection == null) return;
    final index = _nearestWord((local + _grabOffset) / scale);
    if (index == null) return;
    final moved = selection.moveActive(index);
    if (moved != selection) setState(() => _selection = moved);
  }

  String get _selectedText {
    final selection = _selection;
    if (selection == null) return '';
    return _words
        .sublist(selection.start, selection.end + 1)
        .map((w) => w.text)
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final text = _selectedText;
    final timing = [
      if (result.captureMs != null) 'Aufnahme ${result.captureMs} ms',
      'Erkennung ${result.ocrMs} ms',
      '${result.words.length} Wörter',
      '${result.imageSize.width.round()}×${result.imageSize.height.round()} px',
    ].join(' · ');

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = math.min(
                constraints.maxWidth / result.imageSize.width,
                constraints.maxHeight / result.imageSize.height,
              );
              final size = result.imageSize * scale;
              return Center(
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => _onTap(d.localPosition, scale),
                    onPanDown: (d) => _downPosition = d.localPosition,
                    onPanStart: (d) => _onDragStart(d.localPosition, scale),
                    onPanUpdate: (d) => _onDragUpdate(d.localPosition, scale),
                    onPanEnd: (_) => _dragging = false,
                    onPanCancel: () => _dragging = false,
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
                              selection: _selection,
                              showBoxes: _showBoxes,
                              knobGap: _knobGap,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(timing, style: Theme.of(context).textTheme.bodySmall),
              ),
              TextButton(
                onPressed: () => setState(() => _showBoxes = !_showBoxes),
                child: Text(_showBoxes ? 'Rahmen aus' : 'Rahmen an'),
              ),
            ],
          ),
        ),
        Container(
          height: 130,
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black26),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SingleChildScrollView(
            child: Text(
              text.isEmpty
                  ? 'Anfangswort antippen, dann das Endwort. '
                      'Marker ziehen oder antippen, um ihn zu versetzen.'
                  : text,
              style: TextStyle(color: text.isEmpty ? Colors.black45 : Colors.black),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: text.isEmpty
                      ? null
                      : () async {
                          await Clipboard.setData(ClipboardData(text: text));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Kopiert')),
                          );
                        },
                  icon: const Icon(Icons.copy),
                  label: const Text('Kopieren'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed:
                    text.isEmpty ? null : () => setState(() => _selection = null),
                child: const Text('Zurücksetzen'),
              ),
            ],
          ),
        ),
      ],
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

  static const _accent = Color(0xFF2962FF);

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
    final marker = Paint()..color = const Color(0x66FFD600);
    Rect? band;
    int? bandLine;
    void flush() {
      if (band != null) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(band.inflate(1), const Radius.circular(2)),
          marker,
        );
      }
    }

    for (var i = selection.start; i <= selection.end; i++) {
      final rect = _scaled(words[i].box);
      if (words[i].line == bandLine && band != null) {
        band = band.expandToInclude(rect);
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

  void _drawHandle(Canvas canvas, double x, double top, double bottom,
      double knobY, bool active) {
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

/// Minimale Kameraansicht mit Auslöser. Gibt Dateipfad und Aufnahmedauer zurück.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  String? _error;
  bool _taking = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw 'Keine Kamera gefunden.';
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller =
          CameraController(back, ResolutionPreset.max, enableAudio: false);
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (e) {
      if (mounted) setState(() => _error = 'Kamera: $e');
    }
  }

  Future<void> _shoot() async {
    final controller = _controller;
    if (controller == null || _taking) return;
    setState(() => _taking = true);
    try {
      final stopwatch = Stopwatch()..start();
      final file = await controller.takePicture();
      if (!mounted) return;
      Navigator.of(context)
          .pop((path: file.path, ms: stopwatch.elapsedMilliseconds));
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Aufnahme: $e';
          _taking = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Seite fotografieren'),
      ),
      body: SafeArea(
        child: _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_error!, style: const TextStyle(color: Colors.white)),
                ),
              )
            : controller == null
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      Expanded(child: Center(child: CameraPreview(controller))),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: FloatingActionButton.large(
                          onPressed: _taking ? null : _shoot,
                          child: _taking
                              ? const CircularProgressIndicator()
                              : const Icon(Icons.camera),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

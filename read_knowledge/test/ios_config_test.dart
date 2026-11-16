import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Ohne diese Dateien stürzt die App auf iOS ab, sobald ML Kit den Text eines
  // Fotos erkennen soll (MLKTextRecognizer findet sein Modell nicht).
  test('iOS-Projekt liefert die ML-Kit-Modelle für lateinische Schrift mit', () {
    final bundle = Directory('ios/mlkit_bundles/LatinOCRResources.bundle');
    expect(bundle.existsSync(), isTrue, reason: 'Modellordner fehlt');
    final models = bundle.listSync().where((f) => f.path.endsWith('.tflite'));
    expect(models, isNotEmpty, reason: 'Modellordner enthält keine Modelle');

    final project = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    expect(project, contains('path = mlkit_bundles/LatinOCRResources.bundle'));
    expect(project, contains('LatinOCRResources.bundle in Resources */,'),
        reason: 'Modellordner wird nicht in die App kopiert');
  });

  // Aus der getesteten Testversion: ML Kit kommt als statische Bibliothek und
  // braucht diese Linker-Schalter, damit seine Objective-C-Teile geladen werden.
  test('iOS-Projekt linkt ML Kit mit -ObjC und -all_load', () {
    final project = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    final flags = RegExp(r'OTHER_LDFLAGS = \(\s*"\$\(inherited\)",\s*"-ObjC",\s*"-all_load",\s*\);');
    // Debug, Release und Profile des App-Ziels.
    expect(flags.allMatches(project), hasLength(3));
  });
}

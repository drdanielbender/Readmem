import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:read_knowledge/version.dart';

void main() {
  // tool/build.sh schreibt beide Stellen; hier fällt auf, wenn eine von Hand
  // geändert wurde und die Einstellungen eine falsche Version zeigen würden.
  test('lib/version.dart passt zur Version in pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version: *(\d+\.\d+\.\d+)\+(\d+)', multiLine: true).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'version: x.y.z+n in pubspec.yaml');
    expect(appVersion, match!.group(1));
    expect(appBuild, int.parse(match.group(2)!));
  });
}

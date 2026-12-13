// The phone's own text size is the only text-size control this app has.
//
// There is no in-app text-size setting, and that is deliberate: a Flutter app
// inherits the system scale, which is better than any slider we would build. It
// only works while nothing replaces the scale with a fixed value, so this test
// fails if a TextScaler.linear, a textScaleFactor, or a textScaler: override ever
// appears in lib/. An exam-prep app is used by people who need the setting.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the app does not pin the system text scale', () {
    final offenders = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final s = f.readAsStringSync();
      if (s.contains('TextScaler.linear') ||
          s.contains('textScaleFactor') ||
          s.contains('textScaler:')) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty,
        reason: 'the system text scale must reach the app untouched: $offenders');
  });
}

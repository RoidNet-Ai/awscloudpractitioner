import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Regression guard: a category icon name with no entry in the icon map is
/// looked up as null and falls back to a generic placeholder, so the card
/// draws a school building instead of the glyph the data asked for.
void main() {
  test('every icon name in the data has an entry in the icon map', () {
    final names = <String>{};
    void walk(Object? node) {
      if (node is Map) {
        for (final entry in node.entries) {
          if (entry.key == 'icon' && entry.value is String) {
            names.add(entry.value as String);
          } else {
            walk(entry.value);
          }
        }
      } else if (node is List) {
        for (final item in node) {
          walk(item);
        }
      }
    }

    for (final file in Directory('assets')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))) {
      walk(jsonDecode(file.readAsStringSync()));
    }
    expect(names, isNotEmpty, reason: 'no icon names in assets/');

    final src = File('lib/features/home/home_page.dart').readAsStringSync();
    final start = src.indexOf('Map<String, IconData>');
    expect(start, isNonNegative, reason: 'the icon map moved; point this guard at it');
    final body = src.substring(start, src.indexOf('};', start));
    final arms = RegExp(r"'([^'\\]+)'\s*:\s*Icons\.")
        .allMatches(body)
        .map((m) => m.group(1)!)
        .toSet();

    for (final name in names) {
      expect(arms, contains(name),
          reason: "icon '$name' has no entry in the icon map, so it draws the fallback");
    }
  });
}

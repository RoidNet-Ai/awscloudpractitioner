// Every character the app ships has to be drawn by a face the app carries.
//
// The app names Almarai for Arabic with Noto Sans as the fallback (see
// lib/core/theme/app_theme.dart), and both faces are bundled, so nothing falls
// through to the device font. What was missing was the proof: a character in
// neither face renders as a hollow box on the device and as nothing at all in a
// capture, and no string test can see it, because the string is right.
//
// So this reads the cmap of every shipped face and fails on any character the
// app can put on screen that no face carries, naming the source, the key and
// the code point.
//
// The trap, learned on the photo lane's first version: a format-4 segment's
// start..end range is not coverage. A code inside a range can still map to
// glyph 0, which is exactly the empty box this exists to catch, so the glyph
// index is resolved through idRangeOffset and idDelta the way the format says
// and a code only counts when that index is not 0.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:awscloudpractitioner/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

class _Font {
  _Font(this.path) {
    _read(File(path).readAsBytesSync());
  }

  final String path;
  final Set<int> codePoints = <int>{};

  int _u16(ByteData d, int o) => d.getUint16(o, Endian.big);
  int _u32(ByteData d, int o) => d.getUint32(o, Endian.big);

  void _read(Uint8List bytes) {
    final d = ByteData.sublistView(bytes);
    final tables = <String, int>{};
    final count = _u16(d, 4);
    for (var i = 0; i < count; i++) {
      final rec = 12 + i * 16;
      final tag = String.fromCharCodes(bytes.sublist(rec, rec + 4));
      tables[tag] = _u32(d, rec + 8);
    }
    final cmap = tables['cmap'];
    expect(cmap, isNotNull, reason: '$path has no cmap table');
    final subtables = _u16(d, cmap! + 2);
    for (var i = 0; i < subtables; i++) {
      final rec = cmap + 4 + i * 8;
      final sub = cmap + _u32(d, rec + 4);
      switch (_u16(d, sub)) {
        case 4:
          final segX2 = _u16(d, sub + 6);
          final segs = segX2 ~/ 2;
          final endBase = sub + 14;
          final startBase = endBase + segX2 + 2;
          final deltaBase = startBase + segX2;
          final rangeBase = deltaBase + segX2;
          for (var s = 0; s < segs; s++) {
            final start = _u16(d, startBase + s * 2);
            final end = _u16(d, endBase + s * 2);
            if (start == 0xFFFF) continue;
            final delta = d.getInt16(deltaBase + s * 2, Endian.big);
            final rangeOffset = _u16(d, rangeBase + s * 2);
            for (var c = start; c <= end; c++) {
              var glyph = rangeOffset == 0
                  ? (c + delta) & 0xFFFF
                  : _u16(d, rangeBase + s * 2 + rangeOffset + (c - start) * 2);
              if (rangeOffset != 0 && glyph != 0) {
                glyph = (glyph + delta) & 0xFFFF;
              }
              if (glyph != 0) codePoints.add(c);
            }
          }
        case 12:
          final groups = _u32(d, sub + 12);
          for (var g = 0; g < groups; g++) {
            final go = sub + 16 + g * 12;
            final start = _u32(d, go);
            final end = _u32(d, go + 4);
            for (var c = start; c <= end; c++) {
              codePoints.add(c);
            }
          }
      }
    }
    expect(codePoints, isNotEmpty, reason: '$path has an empty cmap');
  }
}

/// One piece of shipped copy: where it lives, which key, and the text.
class _Copy {
  const _Copy(this.source, this.key, this.text);
  final String source;
  final String key;
  final String text;
}

/// Every string the app can put on screen: the string table the UI reads, and
/// the question bank with its explanations.
List<_Copy> _shippedCopy() {
  final out = <_Copy>[];
  // The table itself, not the Dart source: reading it here means a key that is
  // added tomorrow is checked without this file changing, and the key named in
  // a failure is the key the app actually looks up.
  Strings.debugTable.forEach((code, table) {
    table.forEach((key, value) => out.add(_Copy('lib/core/l10n/strings.dart ($code)', key, value)));
  });
  final bank = Directory('assets/questions')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in bank) {
    var n = 0;
    void walk(Object? o, String path) {
      if (o is String) {
        out.add(_Copy(f.path, '$path[$n]', o));
        n++;
      } else if (o is List) {
        for (var i = 0; i < o.length; i++) {
          walk(o[i], '$path[$i]');
        }
      } else if (o is Map) {
        o.forEach((k, v) => walk(v, '$path.$k'));
      }
    }

    walk(jsonDecode(f.readAsStringSync()), r'$');
  }
  return out;
}

void main() {
  test('every character the app ships is carried by a face the app carries', () {
    const faces = [
      'assets/fonts/Almarai-Regular.ttf',
      'assets/fonts/Almarai-Bold.ttf',
      'assets/fonts/NotoSans-Regular.ttf',
    ];
    final covered = <int>{};
    for (final face in faces) {
      expect(File(face).existsSync(), isTrue, reason: face);
      covered.addAll(_Font(face).codePoints);
    }
    expect(covered.length, greaterThan(500),
        reason: 'the cmap parse returned almost nothing, so this gate would '
            'pass over every character');

    final copy = _shippedCopy();
    expect(copy.length, greaterThan(200),
        reason: 'only ${copy.length} strings were read, which is too few to be '
            'the shipped copy, so a pass here would mean nothing');

    var characters = 0;
    final missing = <String>[];
    for (final c in copy) {
      characters += c.text.length;
      for (final rune in c.text.runes) {
        // The Material icon range is drawn by MaterialIcons, not by the text
        // faces, and the shipped faces do not attempt anything above U+FFFF.
        if (rune < 0x20 || rune > 0xFFFF) continue;
        if (rune >= 0xE000 && rune <= 0xF8FF) continue;
        if (!covered.contains(rune)) {
          missing.add('U+${rune.toRadixString(16).toUpperCase().padLeft(4, '0')} '
              '(${String.fromCharCode(rune)}) in ${c.source} "${c.key}"');
        }
      }
    }

    expect(
      missing.toSet(),
      isEmpty,
      reason: 'these characters are in the shipped copy and in no face the app '
          'carries, so a reader sees a hollow box:\n${missing.toSet().join('\n')}',
    );
    expect(characters, greaterThan(20000),
        reason: 'checked ${copy.length} strings and $characters characters');
  });
}

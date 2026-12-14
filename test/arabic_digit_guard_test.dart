// The fleet rule for numerals: an Arabic screen writes ٠١٢٣٤٥٦٧٨٩, except inside a
// Latin name, where a numeral is part of the name and stays exactly as written
// (SHA-256, TLS 1.2, 802.1X). A candidate searches for SHA-256 and meets it on the
// exam paper, so rendering it SHA-٢٥٦ makes the app look translated.
//
// A price is the case the two rules collide on: "USD 1.15" and "TLS 1.2" have the
// same shape. The ruling of 2026-12-13 is that the amount is ours to present and the
// currency code is the store's, so the amount converts and the code does not. Both
// cases are pinned here so the next person does not re-litigate it in a screenshot.
// A number can reach the screen two ways: through context.tr(...), which
// converts the whole finished string so any argument is already covered, or
// through a raw interpolation in a Text, which is only covered when it is
// wrapped in localizeDigits. This scan covers the second case; securityplusprep
// has had it since its own Latin-zero bug, and awscloudpractitioner did not, so
// QA could plant Text('${t('website')} 7') here and watch every gate stay green
// while the same plant turned spp red.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:awscloudpractitioner/core/l10n/digits.dart';

/// The balanced text inside the parentheses that open at [start].
String _inner(String text, int start) {
  var depth = 0;
  for (var i = start; i < text.length; i++) {
    if (text[i] == '(') {
      depth++;
    } else if (text[i] == ')') {
      depth--;
      if (depth == 0) return text.substring(start + 1, i);
    }
  }
  return text.substring(start + 1);
}

void main() {
  test('a numeral inside a Latin name stays Latin', () {
    expect(toArabicDigits('SHA-256'), 'SHA-256');
    expect(toArabicDigits('TLS 1.2'), 'TLS 1.2');
    expect(toArabicDigits('802.1X'), '802.1X');
    expect(toArabicDigits('IPv4 and Base64'), 'IPv4 and Base64');
  });

  test('prose numerals convert', () {
    // Arabic letters break a Latin run, which is what keeps prose numerals out
    // of the name rule. An English sentence is one run and stays Latin.
    expect(toArabicDigits('المنفذ 443 مفتوح'), 'المنفذ ٤٤٣ مفتوح');
    expect(toArabicDigits('النسبة 83%'), 'النسبة ٨٣٪');
    expect(toArabicDigits('Port 443 is open'), 'Port 443 is open');
    expect(localizeDigits('0/2172', 'ar'), '٠/٢١٧٢');
  });

  test('a price keeps the store code and localises the amount', () {
    expect(localizeDigits('USD 1.15', 'ar'), 'USD ١٫١٥');
    expect(localizeDigits('59.99', 'ar'), '٥٩٫٩٩');
    expect(localizeDigits('TRY 149.00', 'ar'), 'TRY ١٤٩٫٠٠');
    expect(localizeDigits('TLS 1.2', 'ar'), 'TLS 1.2');
    expect(localizeDigits('SHA-256', 'ar'), 'SHA-256');
    expect(localizeDigits('USD 1.15', 'en'), 'USD 1.15');
    expect(localizeDigits('USD 1.15', 'es'), 'USD 1.15');
  });

  test('every interpolated number in a visible string goes through a converter',
      () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    expect(files, isNotEmpty,
        reason: 'lib/ is the subject of this test; an empty listing would pass '
            'every check below');

    for (final f in files) {
      final src = f.readAsStringSync();
      final lines = src.split('\n');
      for (final m in RegExp(r'\b(Text|Tab)\s*\(').allMatches(src)) {
        final inner = _inner(src, m.end - 1);
        if (!inner.contains(r'$')) continue;
        if (inner.contains('localizeDigits')) continue;
        if (inner.contains('.tr(')) continue;
        final line = src.substring(0, m.start).split('\n').length;
        final context = lines.sublist(line > 4 ? line - 4 : 0, line).join('\n');
        // An exemption must say why. A bare marker is how a marker list stops
        // meaning anything: the next reader sees no-digit-ok and cannot tell
        // whether anyone thought about it.
        final marker = RegExp(r'no-digit-ok:\s*\S').hasMatch(context) ||
            RegExp(r'no-digit-ok:\s*\S').hasMatch(inner);
        if (marker) {
          continue;
        }
        offenders.add('${f.path}:$line ${inner.replaceAll('\n', ' ').trim()}');
      }
    }
    expect(
        offenders,
        isEmpty,
        reason: 'a number interpolated into a visible string must go through '
            'localizeDigits (or be marked no-digit-ok: <reason> on the same line): '
            '${offenders.take(5).join(' | ')}');
  });
}

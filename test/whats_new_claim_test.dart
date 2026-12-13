// The "What's new" note tells the reader how big the question bank is, and that
// number was typed by hand: it said 600 while the bank held 1,107, in all three
// languages, and the count gate does not look at the app's own strings. A wrong
// number here is the first thing a new user reads about the app.
//
// This test counts the bank and fails when the note disagrees, in each language's
// own digits.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:awscloudpractitioner/core/l10n/digits.dart';
import 'package:awscloudpractitioner/core/l10n/strings.dart';

int _bankSize() {
  var total = 0;
  for (final file in Directory('assets/questions').listSync()) {
    if (file is! File || !file.path.endsWith('.json')) continue;
    if (file.path.endsWith('manifest.json')) continue;
    final data = jsonDecode(file.readAsStringSync());
    total += data is List
        ? data.length
        : ((data as Map)['questions'] as List).length;
  }
  return total;
}

/// The note writes the size with a thousands separator in English and without
/// one elsewhere, so compare the digits and nothing else.
String _digitsOnly(String s) =>
    s.replaceAll(RegExp(r'[^0-9\u0660-\u0669]'), '');

void main() {
  test('the what-is-new note states the real bank size', () {
    final size = _bankSize();
    expect(size, greaterThan(0), reason: 'no questions found in the bank');
    for (final locale in ['en', 'es', 'ar']) {
      final note = Strings(locale).t('whatsNewBody');
      expect(_digitsOnly(note), contains(_digitsOnly(localizeDigits('$size', locale))),
          reason: '$locale note does not state the bank size of $size: the '
              'note reads "${note.split('\n').first}"');
    }
  });

  test('the note does not promise a bank smaller than it ships', () {
    // A stale number can be too high as well as too low, and both mislead.
    final size = _bankSize();
    final note = Strings('en').t('whatsNewBody');
    final claimed = int.parse(RegExp(r'bank to ([\d,]+)').firstMatch(note)!.group(1)!
        .replaceAll(',', ''));
    expect(claimed, size,
        reason: 'the note promises $claimed questions and the bank has $size');
  });
}

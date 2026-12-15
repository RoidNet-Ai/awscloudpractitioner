// Every place the app turns a number into something a person reads, in one
// list, each one asserted to come out in Latin digits (0-9) in Arabic too
// (Muhammad, 2026-12-15: Latin digits in every language).
//
// This is the test that would have caught "1m 35s": that line was not a string
// table entry, it was a formatter in the results page that never called the
// converter, on a screen no rendered-text walk visits. A walk only covers the
// screens it walks; an inventory covers the formatters wherever they are used.
//
// The exemption is named once, at the bottom: English content keeps Latin
// digits, and that is correct rather than a gap. It is not detected by looking
// at a string's language and it is not a list of allowed strings, because both
// drift.
import 'package:awscloudpractitioner/core/l10n/digits.dart';
import 'package:awscloudpractitioner/core/l10n/duration.dart';
import 'package:awscloudpractitioner/core/l10n/money.dart';
import 'package:awscloudpractitioner/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

final _ascii = RegExp(r'[0-9]');
final _arabicIndic = RegExp(r'[\u0660-\u0669]');

void main() {
  test('every number formatter writes Latin digits in Arabic', () {
    final s = Strings('ar');
    final formatters = <String, String Function()>{
      'digit converter': () => localizeDigits('83', 'ar'),
      'prose converter': () => toArabicDigits('المنفذ 443'),
      'date': () => formatDate('2026-12-14', 'ar'),
      'duration': () => durationText(95, 'ar'),
      'duration hours': () => durationText(3600, 'ar'),
      'money': () => formatMoney(1.15, 'USD', 'ar'),
      'score fraction': () => s.t('resultsScore', {'correct': '7', 'total': '12'}),
      'percentage': () => s.t('resultsPct', {'pct': '83'}),
      'question counter': () => s.t('questionOf', {'current': '5', 'total': '18'}),
      'exam question count': () => s.t('examQuestions', {'n': '65'}),
      'exam minutes': () => s.t('examMinutes', {'n': '90'}),
      'daily goal line': () => s.t('settingsDailyGoalSub', {'n': '25'}),
      'reminder time': () => s.t('reminderAt', {'t': '07:30'}),
      'unscored count': () => s.t('resultsUnscored', {'n': '3'}),
    };
    expect(formatters.length, greaterThanOrEqualTo(12),
        reason: 'the inventory shrank; a formatter was dropped from this list '
            'rather than fixed');

    final offenders = <String>[];
    for (final entry in formatters.entries) {
      final text = entry.value();
      expect(text.trim(), isNotEmpty, reason: '${entry.key} produced nothing');
      expect(_arabicIndic.hasMatch(text), isFalse,
          reason: '${entry.key} produced "$text" with Arabic-Indic digits; '
              'the 2026-12-15 rule is Latin digits in every language');
      if (!_ascii.hasMatch(text)) offenders.add('${entry.key}: "$text"');
    }
    expect(offenders, isEmpty,
        reason: 'these formatters lost their Latin digits:\n'
            '${offenders.join('\n')}');
  });

  test('the exemption is named here, once: English content keeps Latin digits',
      () {
    // A question stem, an option and a citation are content, and a technical
    // number in them is written as the material writes it. That is correct, so
    // this asserts it rather than treating it as a gap.
    const content = 'The service listens on TCP 443 and the CA is NIST SP 800-88.';
    expect(toArabicDigits(content), content,
        reason: 'a technical number inside English content must keep its own '
            'digits and its own names');
    expect(localizeDigits('83', 'en'), '83');
    expect(localizeDigits('83', 'es'), '83');
  });
}

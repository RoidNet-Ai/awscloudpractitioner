// The paywall tells the user what the free tier allows: 35% of every domain,
// up to 100 questions per domain. Those numbers live in AppConfig and are
// enforced by FreeTier. Nothing joined them, so changing the rule would
// leave the paywall promising the old one.
//
// This test fails when the constants stop matching the numbers the sentences
// name, and when the gate stops being enforced from the free tier.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:awscloudpractitioner/core/billing/billing.dart';
import 'package:awscloudpractitioner/core/config/app_config.dart';
import 'package:awscloudpractitioner/core/l10n/strings.dart';

/// How each language writes the free share in the paywall sentence.
const Map<String, List<String>> _freeWords = {
  'en': ['35%', '100'],
  'es': ['35 %', '100'],
  'ar': ['35%', '100'],
};

void main() {
  test('the paywall names the free share the code enforces', () {
    expect(AppConfig.freePercent, 35);
    expect(AppConfig.freeCapPerDomain, 100);
    for (final locale in ['en', 'es', 'ar']) {
      final text = Strings(locale).t('paywallSub');
      for (final word in _freeWords[locale]!) {
        // Arabic digits are localised at render; the table holds the
        // pre-localisation form for the percent and cap in ar too.
        expect(text, contains(word),
            reason: '$locale paywall does not state "$word": "$text"');
      }
    }
  });

  test('the free limit is enforced from the free tier, not a literal', () {
    final src = File('lib/features/quiz/quiz_page.dart').readAsStringSync();
    expect(src.contains('FreeTier.isLocked'), isTrue,
        reason: 'the quiz page no longer gates through FreeTier, so the '
            'paywall sentence and the enforced limit can drift apart');
  });

  test('the read-aloud bullet names a capability the gate enforces', () {
    // The fourth bullet claims read aloud. That is only a fair claim if a free
    // user is actually stopped there, so this holds the three sentences to the
    // gate in lib/core/tts/read_aloud.dart and to the rule that decides it.
    final gating = BillingState(configured: true);
    expect(gating.gating, isTrue,
        reason: 'a configured store with no entitlement has to gate');
    expect(gating.copyWith(pro: true).gating, isFalse,
        reason: 'a pro user must not meet the paywall');
    expect(const BillingState().gating, isTrue,
        reason: 'fail-closed: a build with no store key still gates the paid '
            'share, so the bullet sells a wall that is really there');

    final readAloud = File('lib/core/tts/read_aloud.dart').readAsStringSync();
    expect(readAloud.contains('billing.gating'), isTrue,
        reason: 'read aloud no longer consults the gate, so the bullet claims a '
            'benefit nothing enforces');

    for (final locale in ['en', 'es', 'ar']) {
      final text = Strings(locale).t('paywallB4');
      expect(text.trim(), isNotEmpty, reason: '$locale paywallB4 is empty');
    }
    expect(Strings('en').t('paywallB4').toLowerCase(), contains('read aloud'));
    expect(Strings('es').t('paywallB4').toLowerCase(), contains('voz alta'));
    expect(Strings('ar').t('paywallB4'), contains('صوتية'));
  });
}

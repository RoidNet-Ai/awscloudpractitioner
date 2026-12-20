// The store answers and the code must not drift. The ads question is the one
// that bites: this app ships with ads on, so the advertising-ID declaration is
// live, and the day adsEnabled flips to false a form that still says the
// advertising ID is collected becomes a false declaration, in a form a person
// fills by hand.
//
// docs/store/data-safety.md carries an ACTIVE line, and this test fails if it
// disagrees with AppConfig.adsEnabled. Flipping the flag is therefore two edits
// in one commit, and the lane notices if only one was made.
import 'dart:io';

import 'package:awscloudpractitioner/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the store answers match the ads flag', () {
    // Read the flag the app reads. adsEnabled is a getter over AdConfig now -
    // true only when every placement carries a real unit id - so a regex over
    // the source text would be reading a declaration that no longer exists.
    final on = AppConfig.adsEnabled;
    final doc = File('docs/store/data-safety.md').readAsStringSync();

    final m = RegExp(r'^ACTIVE: ads-(on|off)$', multiLine: true).firstMatch(doc);
    expect(m, isNotNull,
        reason: 'docs/store/data-safety.md has no "ACTIVE: ads-on|ads-off" '
            'line, so nothing states which answer set is in force');

    final declared = m!.group(1) == 'on';
    expect(declared, on,
        reason: on
            ? 'AppConfig.adsEnabled is true but the store answers still say ads '
                'are off: the advertising-ID declaration is now false. Update '
                'docs/store/data-safety.md and the Play form together.'
            : 'docs/store/data-safety.md says ads are on while adsEnabled is '
                'false: the answers claim collection the app does not do.');

    // The two answer sets must both be present, so a flip has something to
    // point at rather than a sentence to write from memory.
    expect(doc.contains('## Answers in force now (ads on)'), isTrue);
    expect(doc.contains('## Answers with ads off'), isTrue);
  });

  // The flag is only half of it: if the SDK were started somewhere else, the
  // answers would be wrong whatever the flag said. main() must be the one place
  // that initialises it, behind the flag.
  test('the ads SDK is initialised only behind the flag', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(RegExp(r'MobileAds\.instance\.initialize\(\)').allMatches(main),
        hasLength(1),
        reason: 'expected exactly one MobileAds initialise call, in main()');
    expect(main.contains('AppConfig.adsEnabled'), isTrue,
        reason: 'main() must gate the ads startup on AppConfig.adsEnabled');
  });
}

// The four domain weights are typed into the bank manifest as display strings:
// "24% of the exam" and so on. They are shown on the practice screen, and nothing
// in the repo tied them to anything. A typo there is invisible: 43 instead of 34
// still reads like a percentage, the count gates do not look at it, and no test
// opens the manifest at all.
//
// The published CLF-C02 split is recorded once, here, with its source. The test
// holds the manifest to it, so a weight can only change on purpose, with this list
// edited in the same commit and the reason in the message.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// AWS Certified Cloud Practitioner CLF-C02 domain weights, from the exam guide's
/// "Exam domains and weights" table: Cloud Concepts 24%, Security and Compliance
/// 30%, Cloud Technology and Services 34%, Billing Pricing and Support 12%.
const publishedWeights = <String, int>{
  'concepts': 24,
  'security': 30,
  'services': 34,
  'billing': 12,
};

/// The percentage in a subtitle such as "24% of the exam", or null when the
/// subtitle states no percentage at all.
int? weightIn(String subtitle) {
  final match = RegExp(r'(\d{1,3})\s*%').firstMatch(subtitle);
  return match == null ? null : int.parse(match.group(1)!);
}

void main() {
  test('the manifest states the published weight for every domain', () {
    final manifest =
        jsonDecode(File('assets/questions/manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    final categories = (manifest['categories'] as List)
        .cast<Map<String, dynamic>>();

    final stated = <String, int>{};
    for (final category in categories) {
      final id = category['id'] as String;
      final weight = weightIn('${category['subtitle']}');
      expect(weight, isNotNull,
          reason: 'the $id subtitle no longer states a percentage, so the app '
              'shows a domain with no weight and this test checks nothing');
      stated[id] = weight!;
    }

    expect(stated, publishedWeights,
        reason: 'the manifest and the published CLF-C02 weights disagree. If the '
            'guide really changed, edit publishedWeights in this test in the same '
            'commit and say why');
    expect(stated.values.reduce((a, b) => a + b), 100,
        reason: 'the four domain weights have to add up to the whole exam');
  });

  test('a mistyped weight is caught', () {
    // The parse and the comparison, proven on strings rather than on the manifest:
    // 43 in place of 34 is the typo this exists to catch, and it reads like a
    // percentage to every other gate in the repo.
    final stated = <String, int>{
      'concepts': weightIn('24% of the exam')!,
      'security': weightIn('30% of the exam')!,
      'services': weightIn('43% of the exam')!,
      'billing': weightIn('12% of the exam')!,
    };
    expect(stated, isNot(publishedWeights));
    expect(stated.values.reduce((a, b) => a + b), isNot(100));
    expect(weightIn('Every domain'), isNull,
        reason: 'a subtitle with no percentage has to be reported as missing, '
            'not read as zero');
  });
}

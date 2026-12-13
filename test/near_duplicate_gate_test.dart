// The sibling app shipped this gate for the same reason: a bank that asks one
// question twice in different words looks padded, and the second copy teaches
// nothing. This one catches the near-duplicate, which the template family gate
// next door deliberately cannot see.
//
// Division of labour between the two gates, so neither is mistaken for the other:
//   - template_family_gate_test: the same stem once digits are masked, allowed up
//     to two members. Two members of one family is a legitimate pair of practice
//     items with different numbers, so it passes there.
//   - this gate: pairs whose masked stems are DIFFERENT, whose wording is nearly
//     the same, and whose correct answers say the same thing.
//
// What neither gate sees: a paraphrase in genuinely different words, and a
// rewording whose two answers are phrased differently. The sibling app's
// docs/duplicate-audit.md records the pair that proves it. Only a reading finds
// those, which is why the failure message prints the pairs and
// `tool/dup_scan.dart` prints the whole question: read them before merging.
import 'package:flutter_test/flutter_test.dart';

import '../tool/dup_measure.dart';

void main() {
  test('a question reworded into near-identical words is caught', () {
    // The shape this gate exists for: one stem is the other with a clause
    // dropped, and both items accept the same answer.
    final rows = <QuestionRow>[
      QuestionRow('a1',
          'Which AWS service caches content at edge locations for global delivery?',
          'Amazon CloudFront'),
      QuestionRow('a2', 'Which AWS service caches content at edge locations?',
          'CloudFront'),
      QuestionRow('b1',
          'Which AWS service stores objects in buckets with eleven nines of durability?',
          'Amazon S3'),
    ];
    final pairs = nearDuplicates(rows);
    expect(pairs, isNotEmpty,
        reason: 'a stem that repeats another one word for word and then stops, '
            'answering the same thing, must fail');
    expect(pairs.first.a, 'a1');
    expect(pairs.first.b, 'a2');
  });

  test('two questions about different services are not caught', () {
    // The false positive this gate was shaped around, and the reason the answer
    // test exists: these share a shape and reach a high character ratio, and they
    // are two different services with two different answers.
    final rows = <QuestionRow>[
      QuestionRow('v1', 'What is Amazon EC2?', 'Virtual servers you run in the cloud'),
      QuestionRow('v2', 'What is Amazon ECR?', 'A managed registry for container images'),
      QuestionRow('v3', 'What is Amazon EBS?', 'Block storage volumes for EC2'),
    ];
    expect(nearDuplicates(rows), isEmpty);
  });

  test('the same words with a different answer are two questions', () {
    // Near-identical wording is not enough on its own: the same shape can ask
    // about two different things. Reading the pair is what settles it, and this
    // test holds the rule to that: different answer, not a duplicate.
    final rows = <QuestionRow>[
      QuestionRow('r1', 'Which statement about Reserved Instance scope is correct?',
          'A regional scope applies the discount across AZs'),
      QuestionRow('r2', 'Which statement about Reserved Instance sharing is correct?',
          'Unused discount can apply to other accounts'),
    ];
    expect(nearDuplicates(rows), isEmpty);
  });

  test('a family that only changes the numbers is left to the family gate', () {
    // Deliberate: the family gate allows two members, so this gate must not
    // report the pair that gate allows or the two would contradict each other.
    final rows = <QuestionRow>[
      QuestionRow('d1', 'A subnet has 100 usable addresses. How many are reserved?',
          '5'),
      QuestionRow('d2', 'A subnet has 200 usable addresses. How many are reserved?',
          '5'),
    ];
    expect(nearDuplicates(rows), isEmpty);
  });

  test('a kept pair must still be a pair the measure flags', () {
    // keptAfterReading is the only way a flagged pair is allowed to stay, so a
    // stale entry is a hole: it would excuse a pair that no longer exists while
    // looking like a considered decision. Checked against the bank, so an entry
    // that stops being needed fails here instead of sitting there forever.
    final rows = readBank();
    final flagged = nearDuplicates(rows, honourKept: false)
        .map((p) => pairKey(p.a, p.b))
        .toSet();
    for (final entry in keptAfterReading.entries) {
      expect(flagged, contains(entry.key),
          reason: 'keptAfterReading excuses ${entry.key}, but the measure no '
              'longer flags that pair. Delete the entry, or the list stops '
              'meaning what it says.');
    }
  });

  test('an exception covers its own pair and not the shape around it', () {
    // The kept entry names two ids. The same shape arriving under two new ids has
    // to fail, or the exception would be a hole the size of a question pattern.
    final rows = <QuestionRow>[
      QuestionRow('aw-v-030', 'What is the AWS Well-Architected Framework?',
          'Six pillars of design best practice: operational excellence, security, '
              'reliability, performance efficiency, cost optimization, sustainability'),
      QuestionRow('aw-c-0168',
          'How many pillars does the AWS Well-Architected Framework have?', 'Six'),
      QuestionRow('new-1', 'What is the AWS Well-Architected Framework?',
          'Six pillars of design best practice: operational excellence, security, '
              'reliability, performance efficiency, cost optimization, sustainability'),
      QuestionRow('new-2',
          'How many pillars does the AWS Well-Architected Framework have?', 'Six'),
    ];
    final pairs = nearDuplicates(rows);
    final keys = pairs.map((p) => pairKey(p.a, p.b)).toSet();
    expect(keys, isNot(contains('aw-c-0168|aw-v-030')),
        reason: 'the pair a person read and kept is excused');
    expect(keys, contains('new-1|new-2'),
        reason: 'the same shape under new ids is still a flagged pair');
  });

  test('no two questions in the bank are near-duplicates', () {
    final rows = readBank();
    expect(rows.length, greaterThan(1000),
        reason: 'the bank has to be found and read, or this gate passes by '
            'measuring nothing');

    final pairs = nearDuplicates(rows);
    expect(pairs, isEmpty,
        reason: 'these stems ask one question twice in nearly the same words and '
            'accept the same answer. Run `dart run tool/dup_scan.dart` to read '
            'the full text of each pair, then merge or reword:\n'
            '${pairs.join('\n')}');
  });
}

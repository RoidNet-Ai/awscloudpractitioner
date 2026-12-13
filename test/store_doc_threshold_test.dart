// store/fastlane/README.md tells the next person that categories under 10
// questions are hidden, and 10 there is typed by hand. The rule itself lives in
// QuestionRepository.minQuestionsToShow. Change the constant and the README keeps
// saying 10, which is how a listing ends up describing an app that behaves
// differently from the one on the store.
//
// This reads the constant and the sentence and holds them together.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:awscloudpractitioner/core/data/question_repository.dart';

void main() {
  test('the store README states the threshold the app actually uses', () {
    final readme = File('store/fastlane/README.md');
    expect(readme.existsSync(), isTrue,
        reason: 'the store README is where the listing rule is written down');

    final line = readme
        .readAsLinesSync()
        .where((l) => l.contains('hidden'))
        .firstWhere((l) => l.contains(RegExp(r'\d')),
            orElse: () => '');
    expect(line, isNotEmpty,
        reason: 'no line in the README states the hiding threshold any more, so '
            'this test would pass by finding nothing');

    final stated = RegExp(r'under (\d+) questions').firstMatch(line)?.group(1);
    expect(stated, isNotNull,
        reason: 'the sentence that states the rule changed shape: "$line"');
    expect(int.parse(stated!), QuestionRepository.minQuestionsToShow,
        reason: 'the README says $stated and the app hides categories under '
            '${QuestionRepository.minQuestionsToShow}');
  });
}

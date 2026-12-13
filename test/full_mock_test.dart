// The full-length mock is the only paper in the app that claims the shape of
// the real exam, so the shape is asserted here rather than trusted: 65
// questions, 50 of them scored, the published domain split of the scored part,
// and no repeats.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:awscloudpractitioner/core/config/app_config.dart';
import 'package:awscloudpractitioner/core/exam/full_mock.dart';
import 'package:awscloudpractitioner/core/models/question.dart';

void main() {
  final manifest =
      json.decode(File('assets/questions/manifest.json').readAsStringSync())
          as Map<String, dynamic>;
  final categories = [
    for (final c in manifest['categories'])
      QuizCategory.fromJson(c as Map<String, dynamic>),
  ];
  final bank = <Question>[];
  for (final c in categories) {
    final data = json.decode(
            File('assets/questions/${c.id}.json').readAsStringSync())
        as Map<String, dynamic>;
    for (final q in data['questions']) {
      bank.add(Question.fromJson(c.id, q as Map<String, dynamic>));
    }
  }

  test('the bank and the manifest are not empty', () {
    expect(bank, isNotEmpty, reason: 'the question bank is empty');
    expect(categories.length, AppConfig.domainWeights.length,
        reason: 'the manifest does not have one category per domain weight');
  });

  test('the full mock is 65 questions in 90 minutes, 50 of them scored', () {
    final paper = buildFullMockPaper(
        categories: categories, all: bank, random: Random(7));
    expect(paper.questions.length, 65);
    expect(paper.questions.length, AppConfig.fullMockQuestionCount);
    expect(paper.unscored.length, AppConfig.fullMockUnscoredCount);
    expect(paper.unscored.length, 15);
    expect(paper.scoredTotal, AppConfig.fullMockScoredCount);
    expect(paper.scoredTotal, 50);
    expect(AppConfig.fullMockDurationSec, 90 * 60);
  });

  test('the scored part follows the published 24/30/34/12 split', () {
    final paper = buildFullMockPaper(
        categories: categories, all: bank, random: Random(11));
    final counts = <int>[];
    for (final c in categories) {
      var n = 0;
      for (var i = 0; i < paper.questions.length; i++) {
        if (paper.unscored.contains(i)) continue;
        if (paper.questions[i].categoryId == c.id) n++;
      }
      counts.add(n);
    }
    expect(counts, [12, 15, 17, 6]);
    expect(counts.fold<int>(0, (a, b) => a + b), 50);
  });

  test('unscored indexes are inside the paper and no question repeats', () {
    final paper = buildFullMockPaper(
        categories: categories, all: bank, random: Random(3));
    expect(paper.unscored.every((i) => i >= 0 && i < paper.questions.length),
        isTrue);
    expect(paper.questions.map((q) => q.id).toSet().length,
        paper.questions.length);
  });

  test('apportionment always adds up', () {
    for (final total in [10, 50, 65, 90]) {
      final counts = apportion(total, AppConfig.domainWeights);
      expect(counts.fold<int>(0, (a, b) => a + b), total);
    }
  });
}

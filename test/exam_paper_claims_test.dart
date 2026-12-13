// The exam screen makes three factual claims about the real AWS paper: 65
// questions, 90 minutes, 15 of them unscored. The note that says so is typed
// into the string table in three languages, so the numbers can drift away from
// AppConfig without anything noticing, and the app would then describe a paper
// it no longer builds.
//
// This test reads the constants and checks every language against them. It also
// checks the results screen fills the unscored note from the paper that was
// actually sat, rather than from a number of its own.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';
import 'dart:io';

import 'package:awscloudpractitioner/core/config/app_config.dart';
import 'package:awscloudpractitioner/core/l10n/digits.dart';
import 'package:awscloudpractitioner/core/l10n/strings.dart';
import 'package:awscloudpractitioner/core/models/question.dart';
import 'package:awscloudpractitioner/core/state/app_state.dart';
import 'package:awscloudpractitioner/core/theme/app_theme.dart';
import 'package:awscloudpractitioner/features/quiz/results_page.dart';
import 'package:awscloudpractitioner/features/quiz/session.dart';

Question _q(String id) => Question(
      id: id,
      categoryId: 'd1',
      question: 'Question $id?',
      choices: const ['a', 'b', 'c', 'd'],
      answerIndex: 0,
      explanation: 'x',
      source: 'test',
    );

void main() {
  test('the published-paper note states the numbers the app builds', () {
    final minutes = AppConfig.fullMockDurationSec ~/ 60;
    for (final locale in ['en', 'es', 'ar']) {
      final note = Strings(locale).t('examFullMockNote');
      // Arabic renders its digits as ٠١٢٣٤٥٦٧٨٩, so compare the way the app
      // writes the number rather than the way the source file spells it.
      String d(int n) => localizeDigits('$n', locale);
      expect(note, contains(d(AppConfig.fullMockQuestionCount)),
          reason: '$locale note does not say '
              '${AppConfig.fullMockQuestionCount} questions');
      expect(note, contains(d(minutes)),
          reason: '$locale note does not say $minutes minutes');
      expect(note, contains(d(AppConfig.fullMockUnscoredCount)),
          reason: '$locale note does not say '
              '${AppConfig.fullMockUnscoredCount} are unscored');
    }
  });

  test('the scored and unscored parts add up to the paper', () {
    expect(
        AppConfig.fullMockScoredCount + AppConfig.fullMockUnscoredCount,
        AppConfig.fullMockQuestionCount,
        reason: 'the scored count plus the unscored padding no longer equals '
            'the paper length');
  });

  testWidgets('the results note counts the paper that was sat', (tester) async {
    // Two of these five do not count, so the note must say two.
    final config = QuizConfig(
      title: 'Full-length mock',
      questions: List<Question>.generate(5, (i) => _q('q$i')),
      mode: QuizMode.exam,
      unscored: const {3, 4},
    );
    final outcome = QuizOutcome(
      config: config,
      answers: const {},
      secondsUsed: 12,
    );

    SharedPreferences.setMockInitialValues({'onboarded': true});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final router = GoRouter(routes: [
      GoRoute(
          path: '/', builder: (c, s) => ResultsPage(outcome: outcome)),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: MaterialApp.router(
        theme: AppTheme.build(Brightness.light),
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: router,
      ),
    ));
    await tester.pump();

    expect(find.text('2 of these questions did not count, as on the real exam.'),
        findsOneWidget,
        reason: 'the results note must count the unscored questions in the '
            'paper that was sat');

    // Drain the page's timers so the harness does not report them as pending.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  test('the notes name as many domains as the bank has', () {
    final manifest = jsonDecode(
        File('assets/questions/manifest.json').readAsStringSync()) as Map;
    final domains = (manifest['categories'] as List).length;
    expect(domains, AppConfig.domainWeights.length,
        reason: 'the manifest has $domains categories and the app weights '
            '${AppConfig.domainWeights.length}');
    expect(AppConfig.domainWeights.reduce((a, b) => a + b), closeTo(1.0, 0.001),
        reason: 'the domain weights no longer add up to the whole paper');

    // How each language writes the domain count. If a domain is added or
    // removed, this map and the three sentences change together.
    const words = {
      4: {'en': 'four', 'es': 'cuatro', 'ar': 'الأربعة'},
    };
    final w = words[domains];
    expect(w, isNotNull,
        reason: 'the bank has $domains domains and no language in this test '
            'writes that number: update the notes and the map together');
    for (final locale in ['en', 'es', 'ar']) {
      expect(Strings(locale).t('whatsNewBody'), contains(w![locale]!),
          reason: '$locale what-is-new note does not say there are $domains '
              'domains');
    }
  });
}

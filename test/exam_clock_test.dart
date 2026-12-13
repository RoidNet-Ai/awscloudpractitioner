// Widget-level proof of the exam clock, and the debug-only hook that lets a
// device run reach it. NOT a device proof: this runs in the harness.
//
// The hook is guarded by kDebugMode in main(). This test does not take that on
// trust: it reads main.dart and fails unless the assignment sits inside a
// kDebugMode block, which is the only guard that keeps a release build from
// shortening the paper.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:awscloudpractitioner/core/config/app_config.dart';
import 'package:awscloudpractitioner/core/l10n/strings.dart';
import 'package:awscloudpractitioner/core/models/question.dart';
import 'package:awscloudpractitioner/core/state/app_state.dart';
import 'package:awscloudpractitioner/core/theme/app_theme.dart';
import 'package:awscloudpractitioner/features/quiz/quiz_page.dart';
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

Future<void> _pump(WidgetTester tester, QuizConfig config) async {
  SharedPreferences.setMockInitialValues({'onboarded': true});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (c, s) => QuizPage(config: config)),
    GoRoute(
        path: '/results',
        builder: (c, s) => ResultsPage(outcome: s.extra! as QuizOutcome)),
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
}

void main() {
  test('the clock hook is behind kDebugMode in main()', () {
    final src = File('lib/main.dart').readAsStringSync();
    final at = src.indexOf('debugExamClockSec');
    expect(at, greaterThan(-1),
        reason: 'main.dart no longer reads the debug clock at all');
    final before = src.substring(0, at);
    final guard = before.lastIndexOf('if (kDebugMode)');
    expect(guard, greaterThan(-1),
        reason: 'the debug clock is read outside a kDebugMode guard, so a '
            'release build could shorten the paper');
    // The guard must be the one that wraps this line, not an earlier block:
    // nothing may close it between the guard and the assignment.
    final between = before.substring(guard);
    final opens = '{'.allMatches(between).length;
    final closes = '}'.allMatches(between).length;
    expect(opens - closes, 1,
        reason: 'the kDebugMode guard does not enclose the assignment');
  });

  testWidgets('the paper clock starts at the configured limit', (tester) async {
    expect(AppConfig.fullMockDurationSec, 90 * 60);
    await _pump(
        tester,
        QuizConfig(
          title: 'Full-length mock',
          questions: [_q('a'), _q('b')],
          mode: QuizMode.exam,
          categoryId: 'fullmock',
          timeLimitSec: AppConfig.fullMockDurationSec,
        ));
    expect(find.text('90:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the clock decrements and submits itself at zero', (tester) async {
    await _pump(
        tester,
        QuizConfig(
          title: 'Short clock',
          questions: [_q('a'), _q('b')],
          mode: QuizMode.exam,
          categoryId: 'test',
          timeLimitSec: 3,
        ));
    expect(find.text('00:03'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:02'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    final score = Strings('en').t('resultsScore', {'correct': '0', 'total': '2'});
    expect(find.textContaining(score), findsWidgets,
        reason: 'the paper should submit itself when the clock reaches zero');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}

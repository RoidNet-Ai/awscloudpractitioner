@Tags(['screenshots'])
library;

// Screenshot generator. Run with:
//   flutter test test/screenshot_test.dart --update-goldens
// Goldens land in test/screenshots/*.png and are uploaded by CI.
// NOT part of the default test run (goldens are generated, not compared).

import 'dart:convert';
import 'dart:io';

import 'package:awscloudpractitioner/features/exam/exam_page.dart';
import 'package:awscloudpractitioner/features/home/home_page.dart';
import 'package:awscloudpractitioner/features/paywall/paywall_page.dart';
import 'package:awscloudpractitioner/features/quiz/quiz_page.dart';
import 'package:awscloudpractitioner/features/quiz/session.dart';
import 'package:awscloudpractitioner/features/stats/stats_page.dart';
import 'package:awscloudpractitioner/features/practice/practice_page.dart';
import 'package:awscloudpractitioner/features/search/search_page.dart';
import 'package:awscloudpractitioner/features/settings/settings_page.dart';
import 'package:awscloudpractitioner/core/models/question.dart';
import 'package:awscloudpractitioner/core/data/question_repository.dart';
import 'package:awscloudpractitioner/core/l10n/strings.dart';
import 'package:awscloudpractitioner/core/state/app_state.dart';
import 'package:awscloudpractitioner/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts() async {
  // The faces the app itself carries, so the frame is what a phone shows: the
  // theme names Almarai, and a capture that registered a different family would
  // be a picture of an app nobody has. MaterialIcons comes from FLUTTER_ROOT,
  // which `flutter test` sets.
  Future<ByteData> b(String path) =>
      Future.value(File(path).readAsBytesSync().buffer.asByteData());
  final almarai = FontLoader('Almarai')
    ..addFont(b('assets/fonts/Almarai-Regular.ttf'))
    ..addFont(b('assets/fonts/Almarai-Bold.ttf'));
  await almarai.load();
  final noto = FontLoader('Noto Sans')
    ..addFont(b('assets/fonts/NotoSans-Regular.ttf'));
  await noto.load();
  // A missing icon font is fatal, not skipped: without it every icon in every
  // frame is an empty box and the capture still passes. A set that ships boxes
  // is worse than a red run.
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = root == null || root.isEmpty
      ? null
      : File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons == null || !icons.existsSync()) {
    throw StateError('MaterialIcons font not found under FLUTTER_ROOT: $root');
  }
  final l = FontLoader('MaterialIcons')
    ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()));
  await l.load();
}

/// The theme already names Almarai and Noto Sans, so nothing has to be patched
/// onto it for Arabic any more; the fallback chain is the app's own.
ThemeData _withArabic(ThemeData t) => t;

String _lang = 'en';
Brightness _bright = Brightness.light;

// Seeded repository so screenshot goldens are deterministic: an unseeded
// Random() shuffles answer choices differently every run.
final _repo = QuestionRepository(shuffleSeed: 7);

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child,
  SharedPreferences prefs,
) async {
  // Phone logical size (390x844 dp) at 3x so store-frame text reads
  // like a real phone, not a tablet.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        questionRepositoryProvider.overrideWithValue(_repo),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _withArabic(AppTheme.build(_bright)),
        locale: Locale(_lang),
        supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: child,
      ),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 100));
}


void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generate store screenshots', (tester) async {
    await _loadFonts();
    // Seed realistic progress from real bank ids so the home screenshot
    // shows a live app, including the weakest-area card.
    // Two dates, on purpose. The exam date is pinned, because the stats frame
    // prints it and a frame that prints today's date is a different picture
    // every day. The daily-goal key stays the real today, because the app keys
    // today's progress by that date and a pinned key would show nothing studied.
    //
    // Stopgap: a fixed clock in the capture supersedes this.
    const examDate = '2026-12-15';
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final bank = _repo;
    final all = await tester.runAsync(() => bank.allQuestions()) ?? [];
    final catIds = <String>[];
    for (final q in all) {
      if (!catIds.contains(q.categoryId)) catIds.add(q.categoryId);
    }
    final catA = all.where((q) => q.categoryId == catIds.first).toList();
    final catB = catIds.length > 1
        ? all.where((q) => q.categoryId == catIds[1]).toList()
        : <Question>[];
    final demoAttempts = <String, int>{
      for (final q in catA.take(14)) q.id: 1,
      for (final q in catB.take(12)) q.id: 1,
    };
    final demoCorrect = <String, int>{
      for (final q in catA.take(11)) q.id: 1,
      for (final q in catB.take(9)) q.id: 1,
    };
    final demoMissed = {for (final q in catB.skip(4).take(2)) q.id: 0};
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'attempts': demoAttempts,
        'correct': demoCorrect,
        'missedStreak': demoMissed,
        'bookmarks': <String>[],
        'exams': <dynamic>[
          {
            'categoryId': 'mixed',
            'correct': 51,
            'total': 65,
            'passed': true,
            'secondsUsed': 2400,
            'dateIso': examDate,
          },
        ],
        'daily': {today: 14},
        'themeCode': 'system',
        'dailyGoal': 20,
        'onboarded': true,
        'targetClass': 'A',
        'endorsements': <String>[],
        'disclaimerAccepted': true,
        'lastCategory': 'concepts',
      }),
    });
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;

    final repo = _repo;
    final cats = (await tester.runAsync(() => repo.categories()))!;
    // Category titles come from the app's own manifest and its own localizer,
    // so a second language pass cannot pick up an English category name.
    String catTitle(String lang, String id) {
      final t = Strings(lang).t('cat_$id');
      if (t != 'cat_$id') return t;
      for (final c in cats) {
        if (c.id == id) return c.title;
      }
      throw StateError(
          'no category title for id "$id" in language "$lang": the app has no such '
          'category and no cat_$id string, so the frame would print the raw id');
    }
    final general = (await tester.runAsync(() => repo.questionsFor('concepts')))!;
    final hazmat = (await tester.runAsync(() => repo.questionsFor('security')))!;

    Future<void> shot(String name) => expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('screenshots/$_lang/$name.png'),
        );

    Future<void> answered(List<Question> qs, String cat, bool right) async {
      final q = qs.first;
      final pick = right ? q.answerIndex : (q.answerIndex + 1) % q.choices.length;
      await tester.tap(find.text(q.choices[pick]));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
    }

    // Warm the question cache so the first screen renders loaded data.
    await _pumpScreen(tester, const HomePage(), prefs);
    await _pumpScreen(tester, const HomePage(), prefs);

    for (final lang in ['en', 'ar', 'es']) {
      _lang = lang;
      _bright = Brightness.light;
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('01_home');

      // Rule 1b: a pass that asked for a language must show that language on screen.
      // A pass that rendered the app default instead did not run.
      if (_lang == 'ar') {
        expect(
            find
                .textContaining(RegExp(r"[\u0600-\u06FF]"))
                .evaluate()
                .isNotEmpty,
            isTrue,
            reason: 'SHOT_LANG=ar but nothing Arabic is on screen');
      }
      final qs = general.take(5).toList();
      final quiz = QuizConfig(
        title: catTitle(lang, 'concepts'),
        questions: qs,
        mode: QuizMode.practice,
        categoryId: 'concepts',
      );
      await _pumpScreen(tester, QuizPage(config: quiz), prefs);
      await answered(qs, 'concepts', false);
      await shot('02_quiz');
      // The paywall is the one screen that sells, and it had no frame at all: it
      // appeared only in device captures, so no change to it could be looked at
      // before it shipped. This is the state it shows when the store does not
      // answer, which is what a build with no RevenueCat key does, and it is worth
      // seeing because that is also what a user offline sees.
      await _pumpScreen(
          tester,
          const PaywallPage(args: PaywallArgs(source: PaywallSource.limit)),
          prefs);
      await shot('03_paywall');
      await _pumpScreen(tester, const ExamPage(), prefs);
      await shot('04_exam');
      await _pumpScreen(tester, const StatsPage(), prefs);
      await shot('05_stats');
      await _pumpScreen(tester, const PracticePage(), prefs);
      await shot('06_practice');

      _bright = Brightness.dark;
      final hq = hazmat.take(5).toList();
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: catTitle(lang, 'security'),
                  questions: hq,
                  mode: QuizMode.practice,
                  categoryId: 'security')),
          prefs);
      await answered(hq, 'security', true);
      await shot('07_dark_quiz');
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('08_dark_home');

      _bright = Brightness.light;
      await _pumpScreen(tester, const SearchPage(), prefs);
      await tester.enterText(find.byType(TextField), 'brake');
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pumpAndSettle();
      await shot('09_search');
      await _pumpScreen(tester, const SettingsPage(), prefs);
      await shot('10_settings');

      final dq = general.skip(7).take(5).toList();
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: catTitle(lang, 'concepts'),
                  questions: dq,
                  mode: QuizMode.practice,
                  categoryId: 'daily')),
          prefs);
      await answered(dq, 'daily', true);
      await shot('11_daily');
    }
  });
}

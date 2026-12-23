import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/fullscreen_ads.dart';
import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/l10n/duration.dart';
import '../../core/l10n/explanation_text.dart';
import '../../core/theme/app_theme.dart';
import '../paywall/paywall_page.dart';
import 'session.dart';

class ResultsPage extends ConsumerStatefulWidget {
  const ResultsPage({super.key, required this.outcome});
  final QuizOutcome outcome;

  @override
  ConsumerState<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends ConsumerState<ResultsPage> {
  QuizOutcome get outcome => widget.outcome;

  @override
  void initState() {
    super.initState();
    // Preload while the user reads the result; it may show, capped, when
    // they leave. Never for Pro, never during the quiz itself.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FullScreenAds.preloadInterstitial(
          pro: ref.read(billingProvider).pro);
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = outcome.scoredTotal;
    final correct = outcome.correctCount;
    final unscoredCount = outcome.config.unscored.length;
    final pct = total == 0 ? 0 : (correct / total * 100).round();
    final passed = correct >= (total * AppConfig.passScore).ceil();
    final isExam = outcome.config.mode == QuizMode.exam;

    return Scaffold(
      appBar: AppBar(
        title: Text(outcome.config.title),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const FirstResultPaywallTrigger(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    passed ? Icons.emoji_events : Icons.refresh,
                    size: 56,
                    color: passed ? AppColors.correct(context) : AppColors.warning(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isExam
                        ? context.tr(
                            passed ? 'resultsPassed' : 'resultsFailed')
                        : context.tr('resultsScore',
                            {'correct': '$correct', 'total': '$total'}),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${context.tr('resultsPct', {'pct': '$pct'})}  ·  ${context.tr('resultsScore', {'correct': '$correct', 'total': '$total'})}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(context.tr('resultsTime', {
                    'time': durationText(
                        outcome.secondsUsed,
                        Localizations.localeOf(context).languageCode),
                  })),
                  if (unscoredCount > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      context.tr('resultsUnscored', {'n': '$unscoredCount'}),
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: total == 0 ? 0 : correct / total,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                    color: passed ? AppColors.correct(context) : AppColors.wrong(context),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await FullScreenAds.maybeShowInterstitial(
                  pro: ref.read(billingProvider).pro);
              if (context.mounted) context.go('/home');
            },
            child: Text(context.tr('resultsBackHome')),
          ),
          const SizedBox(height: 16),
          if (outcome.missedIndexes.isNotEmpty) ...[
            Text(context.tr('resultsReview'),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final i in outcome.missedIndexes)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(outcome.config.questions[i].question,
                            style: Theme.of(context).textTheme.titleSmall),
                      ),
                      const SizedBox(height: 8),
                      // The marks are icons, not characters. A tick written as
                      // text came from no face the app ships, so it drew in
                      // whatever the device had or as a box; test/
                      // glyph_coverage_test.dart now fails on exactly that.
                      _MarkedAnswer(
                        icon: Icons.close,
                        color: AppColors.wrong(context),
                        // no-digit-ok: question text, not a count.
                        text: outcome.config.questions[i]
                            .choices[outcome.answers[i] ?? 0],
                      ),
                      _MarkedAnswer(
                        icon: Icons.check,
                        color: AppColors.correct(context),
                        // no-digit-ok: question text, not a count.
                        text: outcome.config.questions[i]
                            .choices[outcome.config.questions[i].answerIndex],
                      ),
                      const SizedBox(height: 6),
                      ExplanationText(outcome.config.questions[i],
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        '${context.tr('sourceLabel')}: ${outcome.config.questions[i].source}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.replay),
              label: Text(context.tr('resultsRetryMissed')),
              onPressed: () {
                final missed = [
                  for (final i in outcome.missedIndexes)
                    outcome.config.questions[i]
                ];
                context.pushReplacement('/quiz',
                    extra: QuizConfig(
                      title: outcome.config.title,
                      questions: missed..shuffle(),
                      mode: QuizMode.practice,
                      categoryId: outcome.config.categoryId,
                    ));
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// One answer line on the results card: a Material icon in the right/wrong
/// colour, then the answer text. The icon keeps the colour the whole line used
/// to carry and the text keeps the line's own colour, so the marks stay
/// distinguishable in either direction and in either script.
class _MarkedAnswer extends StatelessWidget {
  const _MarkedAnswer({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}

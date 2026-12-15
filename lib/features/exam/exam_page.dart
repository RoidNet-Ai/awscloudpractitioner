import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/billing/free_tier.dart';
import '../../core/config/app_config.dart';
import '../../core/state/app_state.dart';
import '../../core/exam/full_mock.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../quiz/session.dart';
import '../../core/l10n/digits.dart';

/// Exam simulator: timed sessions with no feedback until the end.
class ExamPage extends ConsumerWidget {
  const ExamPage({super.key});

  List<Question> _pick(List<Question> pool, int n) {
    final copy = List<Question>.of(pool)..shuffle();
    return copy.take(n).toList();
  }

  int _timeFor(int n) => n * AppConfig.examTimePerQuestionSec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
    final allAsync = ref.watch(allQuestionsProvider);
    final bank = allAsync.value ?? const <Question>[];
    final pro = ref.watch(billingProvider).pro;
    // A free mock is drawn from the free pool only, in every domain; Pro
    // draws from the whole bank.
    final all = FreeTier.filterOpen(
      bank,
      bank,
      ref.watch(progressProvider).unlocksToday,
      pro: pro,
    );

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('examTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.tr('examSubtitle',
                {'pct': '${(AppConfig.passScore * 100).round()}'}),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (all.isNotEmpty) ...[
            _ExamTile(
              title: context.tr('examFullMock'),
              count: AppConfig.fullMockQuestionCount,
              timeSec: AppConfig.fullMockDurationSec,
              icon: Icons.workspace_premium_outlined,
              onTap: () {
                final paper = buildFullMockPaper(categories: cats, all: all);
                if (paper.questions.isEmpty) return;
                context.push('/quiz',
                    extra: QuizConfig(
                      title: context.tr('examFullMock'),
                      questions: paper.questions,
                      mode: QuizMode.exam,
                      categoryId: 'fullmock',
                      timeLimitSec: AppConfig.debugExamClockSec ??
                          AppConfig.fullMockDurationSec,
                      unscored: paper.unscored,
                    ));
              },
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4, right: 4, bottom: 12),
              child: Text(
                context.tr('examFullMockNote') +
                    (pro ? '' : '\n${context.tr('examFreePoolNote')}'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          if (all.isNotEmpty)
            _ExamTile(
              title: context.tr('examAllMixed'),
              count: all.length < 50 ? all.length : 50,
              timeSec: _timeFor(all.length < 50 ? all.length : 50),
              icon: Icons.shuffle,
              onTap: () {
                final n = all.length < 50 ? all.length : 50;
                context.push('/quiz',
                    extra: QuizConfig(
                      title: context.tr('examAllMixed'),
                      questions: _pick(all, n),
                      mode: QuizMode.exam,
                      categoryId: 'mixed',
                      timeLimitSec: _timeFor(n),
                    ));
              },
            ),
          for (final c in cats)
            _CategoryExamTile(category: c, pick: _pick, timeFor: _timeFor),
        ],
      ),
    );
  }
}

class _CategoryExamTile extends ConsumerWidget {
  const _CategoryExamTile(
      {required this.category, required this.pick, required this.timeFor});
  final QuizCategory category;
  final List<Question> Function(List<Question>, int) pick;
  final int Function(int) timeFor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bank =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    if (bank.isEmpty) return const SizedBox.shrink();
    final pro = ref.watch(billingProvider).pro;
    final openCount = pro
        ? bank.length
        : FreeTier.openCountFor(bank.length,
            ref.watch(progressProvider).unlocksToday[category.id] ?? 0);
    final questions = bank.take(openCount).toList();
    final n = questions.length < 20 ? questions.length : 20;
    return _ExamTile(
      title: context.cat(category.id, category.title),
      count: n,
      timeSec: timeFor(n),
      icon: Icons.assignment_outlined,
      onTap: () => context.push('/quiz',
          extra: QuizConfig(
            title: '${context.cat(category.id, context.cat(category.id, category.title))} ${context.tr('examSuffix')}',
            questions: pick(questions, n),
            mode: QuizMode.exam,
            categoryId: category.id,
            timeLimitSec: timeFor(n),
          )),
    );
  }
}

class _ExamTile extends StatelessWidget {
  const _ExamTile({
    required this.title,
    required this.count,
    required this.timeSec,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final int count;
  final int timeSec;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final countStr = context.tr('examQuestions', {'n': '$count'});
    final minStr =
        context.tr('examMinutes', {'n': '${(timeSec / 60).round()}'});
    return Card(
      child: ListTile(
        leading:
            Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(localizeDigits('$countStr  ·  $minStr',
            Localizations.localeOf(context).languageCode)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

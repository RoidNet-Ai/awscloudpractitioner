import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/native_ad_card.dart';
import '../../core/ads/rewarded_unlock_button.dart';
import '../../core/billing/billing.dart';
import '../../core/billing/free_tier.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../quiz/session.dart';
import '../../core/l10n/digits.dart';
import 'package:clock/clock.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  static const Map<String, IconData> _icons = {
    'school': Icons.school,
    'air': Icons.air,
    'link': Icons.link,
    'checklist': Icons.checklist,
    'inventory_2': Icons.inventory_2,
    'warning': Icons.warning_amber,
    'oil_barrel': Icons.oil_barrel,
    'alt_route': Icons.alt_route,
    'airline_seat_recline_normal': Icons.airline_seat_recline_normal,
    'directions_bus': Icons.directions_bus,
    'cloud': Icons.cloud,
    'dns': Icons.dns,
    'payments': Icons.payments,
    'shield': Icons.shield,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
    final allAsync = ref.watch(allQuestionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Flexible(child: Text(context.tr('appName'))),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () => context.push('/stats'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _TodayPlan(),
          const SizedBox(height: 12),
          // Rewarded entry on Home itself, visible while free questions
          // remain - not only after they run out (1.0.1 feedback).
          const RewardedUnlockCard(),
          const SizedBox(height: 20),
          Text(
            context.tr('homeCategories'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final c in cats) _CategoryTile(category: c, icons: _icons),
          // Native ad in the list, labelled, collapses when no fill / Pro.
          const NativeAdCard(),
          const SizedBox(height: 20),
          // One thing after the categories, not three. The exam simulator and the
          // missed questions list are both destinations in the bottom navigation
          // directly below this row, so those two tiles offered a second way to
          // the same place on a screen that is meant to ask for one decision at a
          // time. Question of the day is the only one with no other way in.
          _QuickAction(
            icon: Icons.wb_sunny_outlined,
            label: context.tr('homeQuickDaily'),
            onTap: () {
              final bank = allAsync.value ?? const <Question>[];
              final all = FreeTier.filterOpen(
                bank,
                bank,
                ref.read(progressProvider).unlocksToday,
                pro: ref.read(billingProvider).pro,
              );
              if (all.isEmpty) return;
              // Same question all day: index from the calendar date.
              final now = clock.now();
              final day =
                  DateTime(
                    now.year,
                    now.month,
                    now.day,
                  ).millisecondsSinceEpoch ~/
                  86400000;
              final q = all[(day * 7919) % all.length];
              context.push(
                '/quiz',
                extra: QuizConfig(
                  title: context.tr('homeQuickDaily'),
                  questions: [q],
                  mode: QuizMode.practice,
                  categoryId: 'daily',
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// One decision for the day: a single button that starts today's mixed set,
/// drawn from the weakest area first and from unanswered questions first.
class _TodayPlan extends ConsumerWidget {
  const _TodayPlan();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final bank = ref.watch(allQuestionsProvider).value ?? const <Question>[];
    final all = FreeTier.filterOpen(
      bank,
      bank,
      progress.unlocksToday,
      pro: ref.watch(billingProvider).pro,
    );
    final byCat = {for (final q in all) q.id: q.categoryId};
    final weak = weakestCategoryId(progress.attempts, progress.correct, byCat);
    final pool = [
      for (final q in all)
        if (weak == null || q.categoryId == weak) q,
    ];
    final fresh = pool
        .where((q) => !progress.attempts.containsKey(q.id))
        .toList();
    final seen = pool
        .where((q) => progress.attempts.containsKey(q.id))
        .toList();
    final goal = progress.dailyGoal;
    final left = goal - progress.todayCount;
    final n = left > 0 ? left : goal;
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('homeTodayPlan'),
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('homeTodayPlanBody', {'n': '$n'}),
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('homeDailyProgress', {
                'done': '${progress.todayCount}',
                'goal': '$goal',
              }),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: all.isEmpty
                    ? null
                    : () {
                        final picked = <Question>[
                          ...(fresh..shuffle()),
                          ...(seen..shuffle()),
                        ].take(n).toList()..shuffle();
                        context.push(
                          '/quiz',
                          extra: QuizConfig(
                            title: context.tr('homeTodayPlan'),
                            questions: picked,
                            mode: QuizMode.practice,
                            categoryId: weak ?? 'daily',
                          ),
                        );
                      },
                child: Text(context.tr('homeTodayStart')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends ConsumerWidget {
  const _CategoryTile({required this.category, required this.icons});
  final QuizCategory category;
  final Map<String, IconData> icons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    final progress = ref.watch(progressProvider);
    final pro = ref.watch(billingProvider).pro;
    final openCount = pro
        ? questions.length
        : FreeTier.openCountFor(
            questions.length, progress.unlocksToday[category.id] ?? 0);
    final lockedCount = questions.length - openCount;
    final answered = questions
        .where((q) => progress.attempts.containsKey(q.id))
        .length;
    final empty = questions.isEmpty;
    final allSample = questions.isNotEmpty && questions.every((q) => q.sample);

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context)
              .colorScheme
              .primaryContainer
              .withValues(alpha: empty ? 0.3 : 0.7),
          child: Icon(
            icons[category.icon] ?? Icons.cloud_outlined,
            color: empty
                ? Theme.of(context).disabledColor
                : Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Row(
          children: [
            Flexible(child: Text(context.cat(category.id, category.title))),
            if (allSample) ...[
              const SizedBox(width: 6),
              Chip(
                label: Text(context.tr('sampleTag')),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ],
        ),
        subtitle: Text(
          empty
              ? context.tr('comingSoon')
              : context.tr('questionsCount', {'n': '${questions.length}'}) +
                    // Quiet counter: how much is open, not a wall of locks.
                    (lockedCount > 0
                        ? '  ·  $openCount ${context.tr('freeTag')}'
                        : '') +
                    (answered > 0
                        ? '  ·  ${context.tr('doneN', {'n': '$answered'})}'
                        : ''),
        ),
        trailing: empty
            ? null
            : _AccuracyBadge(questions: questions, progress: progress),
        onTap: empty
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.tr('emptyCategoryBody'))),
              )
            : () {
                ref
                    .read(progressProvider.notifier)
                    .setLastCategory(category.id);
                context.push(
                  '/quiz',
                  extra: QuizConfig(
                    title: context.cat(category.id, category.title),
                    questions: List.of(questions.take(openCount))..shuffle(),
                    mode: QuizMode.practice,
                    categoryId: category.id,
                  ),
                );
              },
      ),
    );
  }
}

/// Per-category accuracy chip: icon + percent, so colour is never the only
/// signal. Hidden until at least one question was answered.
class _AccuracyBadge extends StatelessWidget {
  const _AccuracyBadge({required this.questions, required this.progress});
  final List<Question> questions;
  final ProgressData progress;

  @override
  Widget build(BuildContext context) {
    var attempts = 0;
    var correct = 0;
    for (final q in questions) {
      attempts += progress.attempts[q.id] ?? 0;
      correct += progress.correct[q.id] ?? 0;
    }
    if (attempts == 0) return const Icon(Icons.chevron_right);
    final pct = (correct / attempts * 100).round();
    final Color color;
    final IconData icon;
    if (pct >= 90) {
      color = AppColors.correct(context);
      icon = Icons.check_circle;
    } else if (pct >= 70) {
      color = AppColors.warning(context);
      icon = Icons.timelapse;
    } else {
      color = AppColors.wrong(context);
      icon = Icons.error_outline;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 4),
        Text(
          localizeDigits('$pct%', Localizations.localeOf(context).languageCode),
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
        const Icon(Icons.chevron_right),
      ],
    );
  }
}

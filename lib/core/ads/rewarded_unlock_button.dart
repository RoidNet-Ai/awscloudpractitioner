import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../billing/billing.dart';
import '../billing/free_tier.dart';
import '../config/app_config.dart';
import '../data/question_repository.dart';
import '../l10n/strings.dart';
import '../state/app_state.dart';
import 'fullscreen_ads.dart';

/// The rewarded entry point, visible BEFORE the free share runs out.
///
/// Muhammad's 1.0.1 feedback: the rewarded option only appeared inside an
/// expanded practice tile and on the paywall, so a user with free questions left
/// questions never saw it. This button therefore sits on Home, at the top of
/// Practice, and next to every locked row. It shows a loading state while
/// the ad loads, a clear message when no ad is available, and grants the
/// +10 only from the SDK's onUserEarnedReward callback (inside
/// [FullScreenAds.showRewarded]); a dismissal or failure grants nothing.
class RewardedUnlockButton extends ConsumerStatefulWidget {
  const RewardedUnlockButton({
    super.key,
    required this.categoryId,
    required this.domainTotal,
    this.filled = false,
  });

  final String categoryId;
  final int domainTotal;

  /// Filled (primary) style for the Home/Practice card; outlined next to
  /// locked rows where Pro is the primary action.
  final bool filled;

  @override
  ConsumerState<RewardedUnlockButton> createState() =>
      _RewardedUnlockButtonState();
}

class _RewardedUnlockButtonState extends ConsumerState<RewardedUnlockButton> {
  bool _loading = false;

  Future<void> _watch() async {
    if (_loading) return;
    setState(() => _loading = true);
    var earned = false;
    try {
      earned = await FullScreenAds.showRewarded();
    } catch (_) {
      earned = false;
    }
    if (!mounted) return;
    setState(() => _loading = false);
    if (!earned) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('rewardedUnavailable'))),
      );
      return;
    }
    final granted = await ref
        .read(progressProvider.notifier)
        .grantRewarded(widget.categoryId, widget.domainTotal);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted > 0
              ? context.tr('rewardedDone', {'n': '$granted'})
              : context.tr('rewardedUnavailable'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pro = ref.watch(billingProvider).pro;
    final progress = ref.watch(progressProvider);
    final room = FreeTier.rewardedRoomFor(
      widget.domainTotal,
      progress.unlocksToday[widget.categoryId] ?? 0,
    );
    if (pro ||
        widget.domainTotal <= 0 ||
        room <= 0 ||
        progress.rewardedGrantsLeft(widget.categoryId) <= 0) {
      return const SizedBox.shrink();
    }
    final label = _loading
        ? context.tr('rewardedLoading')
        : context.tr(
            'rewardedWatchOpen',
            {'n': '${AppConfig.rewardedUnlockCount}'},
          );
    final icon = _loading
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.ondemand_video_outlined);
    final onPressed = _loading ? null : _watch;
    return widget.filled
        ? FilledButton.icon(
            key: const ValueKey('rewarded-unlock-button'),
            icon: icon,
            label: Text(label),
            onPressed: onPressed,
          )
        : OutlinedButton.icon(
            key: const ValueKey('rewarded-unlock-button'),
            icon: icon,
            label: Text(label),
            onPressed: onPressed,
          );
  }
}

/// One calm card with the rewarded button, for Home and the top of Practice.
/// Picks the last-studied domain when it still has rewarded room, otherwise
/// the first domain that does, so the +10 always lands somewhere real.
/// Hidden for Pro and when every domain's daily rewarded room is used up.
class RewardedUnlockCard extends ConsumerWidget {
  const RewardedUnlockCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(billingProvider).pro) return const SizedBox.shrink();
    final progress = ref.watch(progressProvider);
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final bank = ref.watch(allQuestionsProvider).value ?? const [];
    if (cats.isEmpty || bank.isEmpty) return const SizedBox.shrink();
    final totals = <String, int>{};
    for (final q in bank) {
      totals[q.categoryId] = (totals[q.categoryId] ?? 0) + 1;
    }
    bool eligible(String id) =>
        (totals[id] ?? 0) > 0 &&
        progress.rewardedGrantsLeft(id) > 0 &&
        FreeTier.rewardedRoomFor(totals[id]!, progress.unlocksToday[id] ?? 0) >
            0;
    final ordered = [
      if (progress.lastCategory.isNotEmpty) progress.lastCategory,
      for (final c in cats) c.id,
    ];
    String? chosen;
    for (final id in ordered) {
      if (eligible(id)) {
        chosen = id;
        break;
      }
    }
    if (chosen == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.cloud_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.tr('rewardedCardSub'),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            RewardedUnlockButton(
              categoryId: chosen,
              domainTotal: totals[chosen]!,
              filled: true,
            ),
          ],
        ),
      ),
    );
  }
}

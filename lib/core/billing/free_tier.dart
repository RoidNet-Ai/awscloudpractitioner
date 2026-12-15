import '../config/app_config.dart';
import '../models/question.dart';

/// Free versus Pro split, the fleet rule (dgsprep is the reference):
/// 35% of every domain is free, rounded to the nearest question and capped
/// at 100 open questions per domain. The first [freeCountFor] questions of a
/// domain, in bank order, are open to everyone; the rest is Pro. A rewarded
/// ad opens 10 more questions in the same domain for that day.
///
/// For this bank that is: concepts 213 -> 75 free, security 293 -> 100
/// (capped), services 471 -> 100 (capped), billing 270 -> 95 free.
/// 370 free of 1,247; 877 locked.
class FreeTier {
  FreeTier._();

  /// Questions a free user may open in a domain of [total] questions.
  /// Integer arithmetic on purpose, as in dgsprep: (n * 0.35).round() turns
  /// 10 into 3, because 0.35 is stored as 0.34999... and 3.5 rounds down.
  static int freeCountFor(int total) {
    if (total <= 0) return 0;
    final c = (total * AppConfig.freePercent + 50) ~/ 100;
    return c < AppConfig.freeCapPerDomain ? c : AppConfig.freeCapPerDomain;
  }

  /// Open questions in a domain: the free share plus today's rewarded
  /// unlocks, never more than the domain holds.
  static int openCountFor(int total, int rewardedUnlocks) {
    final open = freeCountFor(total) + (rewardedUnlocks < 0 ? 0 : rewardedUnlocks);
    return open > total ? total : open;
  }

  /// The most questions rewarded ads may open in one domain in one day: 40%
  /// of the paid questions, and never the whole paid share, so a domain is
  /// never fully open without Pro (dgsprep's rewardedLimitFor).
  static int rewardedLimitFor(int total) {
    final paid = total - freeCountFor(total);
    if (paid <= 1) return 0;
    final pct = paid * 40 ~/ 100;
    final allButOne = paid - 1;
    return pct < allButOne ? pct : allButOne;
  }

  /// Paid questions a rewarded ad can still open today in this domain.
  static int rewardedRoomFor(int total, int rewardedUnlocks) {
    final room = rewardedLimitFor(total) - rewardedUnlocks;
    return room > 0 ? room : 0;
  }

  /// Ids of every question open to this user. [all] must be the whole bank
  /// in bank order; a question's place in its domain decides whether it is
  /// in the free share. Pro opens everything.
  static Set<String> openIds(
    List<Question> all,
    Map<String, int> rewardedUnlocks, {
    required bool pro,
  }) {
    if (pro) return {for (final q in all) q.id};
    final totals = <String, int>{};
    for (final q in all) {
      totals[q.categoryId] = (totals[q.categoryId] ?? 0) + 1;
    }
    final seen = <String, int>{};
    final out = <String>{};
    for (final q in all) {
      final index = seen[q.categoryId] ?? 0;
      seen[q.categoryId] = index + 1;
      final open = openCountFor(
        totals[q.categoryId] ?? 0,
        rewardedUnlocks[q.categoryId] ?? 0,
      );
      if (index < open) out.add(q.id);
    }
    return out;
  }

  /// [questions] narrowed to the ones this user may open. A question that is
  /// not in the bank at all (a test fixture) is left alone: the gate judges
  /// bank questions, and an unknown id is not evidence of a locked one.
  static List<Question> filterOpen(
    List<Question> questions,
    List<Question> all,
    Map<String, int> rewardedUnlocks, {
    required bool pro,
  }) {
    if (pro || all.isEmpty) return List.of(questions);
    final open = openIds(all, rewardedUnlocks, pro: false);
    final bankIds = {for (final q in all) q.id};
    return [
      for (final q in questions)
        if (!bankIds.contains(q.id) || open.contains(q.id)) q,
    ];
  }

  /// True when [q] is a bank question this user may not open yet.
  static bool isLocked(
    Question q,
    List<Question> all,
    Map<String, int> rewardedUnlocks, {
    required bool pro,
  }) {
    if (pro || all.isEmpty) return false;
    if (!all.any((x) => x.id == q.id)) return false;
    return !openIds(all, rewardedUnlocks, pro: false).contains(q.id);
  }
}

// The free tier is the fleet rule: 35% of every domain, rounded and capped
// at 100, fail-closed without a RevenueCat key, and a rewarded ad opens 10
// more questions in the same domain for that day. These tests pin the
// numbers for this bank and the behaviour at every gate that reads them.
import 'dart:convert';

import 'package:awscloudpractitioner/core/billing/billing.dart';
import 'package:awscloudpractitioner/core/billing/free_tier.dart';
import 'package:awscloudpractitioner/core/config/app_config.dart';
import 'package:awscloudpractitioner/core/models/question.dart';
import 'package:awscloudpractitioner/core/state/app_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Question _q(String domain, int i) => Question(
      id: '$domain-$i',
      categoryId: domain,
      question: 'q$i',
      choices: const ['a', 'b', 'c', 'd'],
      answerIndex: 0,
      explanation: 'e',
      source: 's',
    );

List<Question> _bank(Map<String, int> sizes) => [
      for (final e in sizes.entries)
        for (var i = 0; i < e.value; i++) _q(e.key, i),
    ];

void main() {
  group('freeCountFor matches dgsprep rounding and the cap', () {
    test('this bank, domain by domain', () {
      expect(FreeTier.freeCountFor(213), 75, reason: 'concepts');
      expect(FreeTier.freeCountFor(293), 100, reason: 'security, capped');
      expect(FreeTier.freeCountFor(471), 100, reason: 'services, capped');
      expect(FreeTier.freeCountFor(270), 95, reason: 'billing');
    });

    test('edges', () {
      expect(FreeTier.freeCountFor(0), 0);
      expect(FreeTier.freeCountFor(10), 4,
          reason: 'integer arithmetic: 3.5 rounds up, float 0.35 would not');
      expect(FreeTier.freeCountFor(1000), AppConfig.freeCapPerDomain);
    });
  });

  group('openIds', () {
    final bank = _bank({'concepts': 213, 'security': 293, 'services': 471, 'billing': 270});

    test('free user gets exactly the free share of each domain', () {
      final open = FreeTier.openIds(bank, const {}, pro: false);
      expect(open.length, 370);
      expect(open.contains('concepts-74'), isTrue);
      expect(open.contains('concepts-75'), isFalse);
      expect(open.contains('billing-94'), isTrue);
      expect(open.contains('billing-95'), isFalse);
      expect(open.contains('services-99'), isTrue);
      expect(open.contains('services-100'), isFalse);
    });

    test('pro opens everything', () {
      expect(FreeTier.openIds(bank, const {}, pro: true).length, 1247);
    });

    test('rewarded unlocks open the next questions in that domain only', () {
      final open = FreeTier.openIds(bank, const {'concepts': 10}, pro: false);
      expect(open.length, 380);
      expect(open.contains('concepts-84'), isTrue);
      expect(open.contains('concepts-85'), isFalse);
      expect(open.contains('billing-95'), isFalse);
    });

    test('filterOpen and isLocked agree, unknown ids are left alone', () {
      final locked = _q('concepts', 200);
      final unknown = _q('fixture', 0);
      expect(FreeTier.isLocked(locked, bank, const {}, pro: false), isTrue);
      expect(FreeTier.isLocked(locked, bank, const {}, pro: true), isFalse);
      expect(FreeTier.isLocked(unknown, bank, const {}, pro: false), isFalse);
      final filtered = FreeTier.filterOpen(
          [_q('concepts', 0), locked, unknown], bank, const {},
          pro: false);
      expect(filtered.map((q) => q.id), ['concepts-0', 'fixture-0']);
    });
  });

  group('rewarded room', () {
    test('never opens the whole paid share', () {
      // concepts: 138 paid, 40% is 55.
      expect(FreeTier.rewardedLimitFor(213), 55);
      expect(FreeTier.rewardedRoomFor(213, 50), 5);
      expect(FreeTier.rewardedRoomFor(213, 55), 0);
      expect(FreeTier.rewardedRoomFor(213, 999), 0);
    });
  });

  group('fail-closed billing', () {
    test('no key and no entitlement still gates', () {
      expect(const BillingState().gating, isTrue,
          reason: 'unconfigured must not unlock the paid share');
      expect(const BillingState(configured: true).gating, isTrue);
      expect(const BillingState(error: 'init').gating, isTrue);
    });

    test('cached or confirmed pro does not gate', () {
      expect(const BillingState(pro: true).gating, isFalse);
    });

    test('six products, welcome pair, fallback prices from the study', () {
      expect(BillingConfig.currentProducts,
          ['pro_weekly', 'pro_monthly', 'pro_yearly', 'pro_lifetime']);
      expect(BillingConfig.welcomeProducts,
          ['pro_yrdisc', 'pro_lifetime_discount']);
      expect(BillingConfig.fallbackPrices['pro_weekly'], r'$4.99');
      expect(BillingConfig.fallbackPrices['pro_monthly'], r'$9.99');
      expect(BillingConfig.fallbackPrices['pro_yearly'], r'$39.99');
      expect(BillingConfig.fallbackPrices['pro_yrdisc'], r'$24.99');
      expect(BillingConfig.fallbackPrices['pro_lifetime'], r'$49.99');
      expect(BillingConfig.fallbackPrices['pro_lifetime_discount'], r'$29.99');
      // Longest-first matching: pro_lifetime must not shadow the discount.
      expect(BillingConfig.allProducts.first, 'pro_lifetime_discount');
    });
  });

  group('rewarded grants persist for the day and reset', () {
    test('grant, cap and daily reset', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
          overrides: [prefsProvider.overrideWithValue(prefs)]);
      addTearDown(container.dispose);
      final notifier = container.read(progressProvider.notifier);

      expect(await notifier.grantRewarded('concepts', 213), 10);
      expect(container.read(progressProvider).unlocksToday['concepts'], 10);
      expect(await notifier.grantRewarded('concepts', 213), 10);
      expect(await notifier.grantRewarded('concepts', 213), 10);
      expect(await notifier.grantRewarded('concepts', 213), 0,
          reason: 'three grants per domain per day');
      expect(container.read(progressProvider).unlocksToday['concepts'], 30);

      // Persisted: a fresh container over the same prefs sees the unlocks.
      final again = ProviderContainer(
          overrides: [prefsProvider.overrideWithValue(prefs)]);
      addTearDown(again.dispose);
      expect(again.read(progressProvider).unlocksToday['concepts'], 30);

      // Yesterday's unlocks are worth nothing today.
      final raw = jsonDecode(prefs.getString('progress_v1')!)
          as Map<String, dynamic>;
      raw['rewardedDay'] = '2000-01-01';
      await prefs.setString('progress_v1', jsonEncode(raw));
      final stale = ProviderContainer(
          overrides: [prefsProvider.overrideWithValue(prefs)]);
      addTearDown(stale.dispose);
      expect(stale.read(progressProvider).unlocksToday, isEmpty);
      expect(stale.read(progressProvider).rewardedGrantsLeft('concepts'),
          AppConfig.rewardedGrantsPerDomainPerDay);
    });
  });
}

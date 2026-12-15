import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Muhammad's 1.0.1 feedback, pinned so it cannot regress silently:
/// the banner was below/behind the bottom bar, and the rewarded entry only
/// appeared after the free share ran out (expanded tile / paywall only).
void main() {
  test('banner sits above the NavigationBar in the shell Scaffold', () {
    final app = File('lib/app.dart').readAsStringSync();
    final bottom = app.indexOf('bottomNavigationBar: Column(');
    final banner = app.indexOf('const BannerAdBar()');
    final nav = app.indexOf('NavigationBar(', bottom);
    expect(bottom, greaterThanOrEqualTo(0));
    expect(banner, greaterThan(bottom),
        reason: 'banner must be inside the bottomNavigationBar Column');
    expect(nav, greaterThan(banner),
        reason: 'banner must come before (above) the NavigationBar');
    expect(app, isNot(contains('Expanded(child: _FirstRunGate')),
        reason: 'the old below-the-nav-bar Column must stay gone');
  });

  test('rewarded entry is on Home and Practice before free runs out', () {
    final home = File('lib/features/home/home_page.dart').readAsStringSync();
    final practice =
        File('lib/features/practice/practice_page.dart').readAsStringSync();
    expect(home, contains('RewardedUnlockCard'));
    expect(practice, contains('RewardedUnlockCard'));
    expect(practice, contains('RewardedUnlockButton'),
        reason: 'locked rows keep their own rewarded entry');
  });

  test('rewarded button has loading/failure states and grants on earn only',
      () {
    final btn =
        File('lib/core/ads/rewarded_unlock_button.dart').readAsStringSync();
    expect(btn, contains('rewardedLoading'));
    expect(btn, contains('rewardedUnavailable'));
    expect(btn, contains('FullScreenAds.showRewarded()'));
    expect(btn, contains('grantRewarded'));
    final ads = File('lib/core/ads/fullscreen_ads.dart').readAsStringSync();
    expect(ads, contains('onUserEarnedReward'));
  });

  test('version is 1.0.2+4 and proguard keeps survive', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: 1.0.2+4'));
    final proguard =
        File('android/app/proguard-rules.pro').readAsStringSync();
    expect(proguard, contains('androidx.work'));
    expect(proguard, contains('androidx.room'));
  });
}

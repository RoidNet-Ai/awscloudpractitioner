import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_config.dart';
import 'ads_init.dart';
import 'package:clock/clock.dart';

/// Full-screen ads: rewarded (opt-in only, the reward is granted exclusively
/// from the SDK's onUserEarnedReward callback) and interstitial (a natural
/// break only, capped so it never nags: at most one per 3 minutes and 4 per
/// day, never in the first 90 seconds of a session, never for Pro).
/// Everything is a no-op until AdsInit is ready and the ids are real.
class FullScreenAds {
  FullScreenAds._();

  static final DateTime _startedAt = clock.now();

  static const _interLastKey = 'ad_inter_last';
  static const _interDayKey = 'ad_inter_day';
  static const _interCountKey = 'ad_inter_count';
  static const int _interMinGapSec = 180;
  static const int _interMaxPerDay = 4;
  static const int _interFirstSec = 90;

  static bool get _ready => AdsInit.adsReady.value && AdConfig.isConfigured;

  /// Whether the session has run long enough for an interstitial.
  ///
  /// Pure and public so a test can prove the threshold: the SDK is needed to
  /// load an ad and to make [_ready] true, so a test that waits for the whole
  /// path never reaches this line. A fixed clock makes every difference zero,
  /// which would leave the gate closed forever with nothing failing.
  static bool pastFirstGate(DateTime now, DateTime startedAt) =>
      now.difference(startedAt).inSeconds >= _interFirstSec;

  static String _today() {
    final n = clock.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  // ---------------- rewarded ----------------

  /// Shows one rewarded ad. Returns true only when the user earned the
  /// reward; a load failure, a dismissal without the reward, or ads being
  /// off all return false and grant nothing.
  static Future<bool> showRewarded() async {
    if (!_ready) return false;
    final loaded = Completer<RewardedAd?>();
    RewardedAd.load(
      adUnitId: AdConfig.rewardedUnitId,
      request: AdRequest(nonPersonalizedAds: true),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (!loaded.isCompleted) loaded.complete(ad);
        },
        onAdFailedToLoad: (error) {
          debugPrint('${AdsInit.logTag}: rewarded failed ${error.code} ${error.message}');
          if (!loaded.isCompleted) loaded.complete(null);
        },
      ),
    );
    final ad = await loaded.future
        .timeout(const Duration(seconds: 20), onTimeout: () => null);
    if (ad == null) return false;
    final earned = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!earned.isCompleted) earned.complete(false);
      },
      onAdFailedToShowFullScreenContent: (a, error) {
        a.dispose();
        if (!earned.isCompleted) earned.complete(false);
      },
    );
    await ad.show(
      onUserEarnedReward: (_, _) {
        if (!earned.isCompleted) earned.complete(true);
      },
    );
    // The reward callback fires before dismissal; give the dismissal a
    // moment so the caller does not rebuild under a closing ad.
    final result = await earned.future
        .timeout(const Duration(minutes: 2), onTimeout: () => false);
    return result;
  }

  // ---------------- interstitial ----------------

  static InterstitialAd? _interstitial;
  static bool _interLoading = false;

  static Future<bool> _underCap() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt(_interLastKey) ?? 0;
    final now = clock.now().millisecondsSinceEpoch;
    if (now - last < _interMinGapSec * 1000) return false;
    final count =
        prefs.getString(_interDayKey) == _today() ? (prefs.getInt(_interCountKey) ?? 0) : 0;
    return count < _interMaxPerDay;
  }

  static Future<void> _stamp() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_interLastKey, clock.now().millisecondsSinceEpoch);
    final count =
        prefs.getString(_interDayKey) == _today() ? (prefs.getInt(_interCountKey) ?? 0) : 0;
    await prefs.setString(_interDayKey, _today());
    await prefs.setInt(_interCountKey, count + 1);
  }

  /// Preloads during a results screen so the ad is ready when the user
  /// leaves it. Never shows anything by itself.
  static Future<void> preloadInterstitial({required bool pro}) async {
    if (pro || !_ready || _interstitial != null || _interLoading) return;
    if (!await _underCap()) return;
    _interLoading = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: AdRequest(nonPersonalizedAds: true),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          _interLoading = false;
        },
        onAdFailedToLoad: (_) {
          _interstitial = null;
          _interLoading = false;
        },
      ),
    );
  }

  /// Shows the preloaded interstitial at a natural break (leaving the
  /// results screen). Completes when the ad is dismissed, fails, or is
  /// skipped by a cap, so navigation can simply await it.
  static Future<void> maybeShowInterstitial({required bool pro}) async {
    if (pro || !_ready) return;
    if (!pastFirstGate(clock.now(), _startedAt)) return;
    if (!await _underCap()) return;
    final ad = _interstitial;
    _interstitial = null;
    if (ad == null) return;
    await _stamp();
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!done.isCompleted) done.complete();
      },
    );
    await ad.show();
    await done.future.timeout(const Duration(minutes: 2), onTimeout: () {});
  }

  // ---------------- app open ----------------
  // Shown only when the user returns from the background (never on cold
  // start), at most once per 4 hours, never for Pro.
  static AppOpenAd? _appOpen;
  static bool _appOpenLoading = false;
  static DateTime? _appOpenShownAt;

  static void preloadAppOpen({required bool pro}) {
    if (pro || !_ready || _appOpen != null || _appOpenLoading) return;
    _appOpenLoading = true;
    AppOpenAd.load(
      adUnitId: AdConfig.appOpenUnitId,
      request: AdRequest(nonPersonalizedAds: true),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpen = ad;
          _appOpenLoading = false;
          debugPrint('${AdsInit.logTag}: app-open loaded');
        },
        onAdFailedToLoad: (error) {
          _appOpen = null;
          _appOpenLoading = false;
          debugPrint(
              '${AdsInit.logTag}: app-open ${error.code} ${error.message}');
        },
      ),
    );
  }

  static Future<void> maybeShowAppOpen({required bool pro}) async {
    if (pro || !_ready) return;
    final last = _appOpenShownAt;
    if (last != null &&
        clock.now().difference(last) < const Duration(hours: 4)) {
      return;
    }
    final ad = _appOpen;
    _appOpen = null;
    if (ad == null) {
      preloadAppOpen(pro: pro);
      return;
    }
    _appOpenShownAt = clock.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        preloadAppOpen(pro: pro);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        preloadAppOpen(pro: pro);
      },
    );
    debugPrint('${AdsInit.logTag}: app-open showing');
    await ad.show();
  }
}

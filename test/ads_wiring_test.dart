import 'dart:io';

import 'package:awscloudpractitioner/core/ads/ad_config.dart';
import 'package:awscloudpractitioner/core/ads/ads_init.dart';
import 'package:flutter_test/flutter_test.dart';

/// The ads path is only real if the identifiers are, and the fleet has 49 apps
/// where the SDK never initialised and nothing failed. These tests fail when an
/// id is absent, is Google's test publisher, or is wired into one place and not
/// the others, and they drive the bootstrap through a refusal and a success.
void main() {
  group('the committed identifiers are real', () {
    test('every id is a real AdMob id, not the test publisher', () {
      expect(AdConfig.isReal(AdConfig.androidAppId), isTrue,
          reason: 'android app id: ${AdConfig.androidAppId}');
      expect(AdConfig.isReal(AdConfig.iosAppId), isTrue,
          reason: 'ios app id: ${AdConfig.iosAppId}');
      expect(AdConfig.isReal(AdConfig.androidBannerUnitId), isTrue,
          reason: 'android banner unit: ${AdConfig.androidBannerUnitId}');
      expect(AdConfig.isReal(AdConfig.iosBannerUnitId), isTrue,
          reason: 'ios banner unit: ${AdConfig.iosBannerUnitId}');
      for (final id in AdConfig.allIds) {
        expect(AdConfig.isReal(id), isTrue, reason: 'ad id: $id');
        expect(id, startsWith('ca-app-pub-1953373847953177'),
            reason: 'every id belongs to this app record: $id');
      }
      expect(AdConfig.allIds.length, 12,
          reason: 'app id + banner/interstitial/rewarded/native/app-open, '
              'on both platforms');
      expect(AdConfig.isConfigured, isTrue);
    });

    test('an absent, malformed or test id is refused', () {
      expect(AdConfig.isReal(''), isFalse);
      expect(AdConfig.isReal('ca-app-pub-3940256099942544/6300978111'), isFalse);
      expect(AdConfig.isReal('ca-app-pub-1953373847953177~'), isFalse);
      expect(AdConfig.isReal('not-an-id'), isFalse);
    });

    test('Android gets the id through the placeholder, from the property', () {
      final props = File('android/gradle.properties').readAsStringSync();
      expect(props, contains('ADMOB_APP_ID_ANDROID=${AdConfig.androidAppId}'),
          reason: 'the app id is not in android/gradle.properties');

      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('ADMOB_APP_ID_ANDROID'));
      expect(gradle, contains('manifestPlaceholders["admobAppId"] = admobAppId'),
          reason: 'the placeholder is not set for every build type');
      expect(gradle, contains('ca-app-pub-3940256099942544'),
          reason: 'the build does not refuse the test publisher');

      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('com.google.android.gms.ads.APPLICATION_ID'));
      expect(manifest, contains(r'android:value="${admobAppId}"'),
          reason: 'the manifest does not read the placeholder');
    });

    test('iOS gets the id from the xcconfig through Info.plist', () {
      final cfg = File('ios/Flutter/AdMob.xcconfig').readAsStringSync();
      expect(cfg, contains('ADMOB_APP_ID = ${AdConfig.iosAppId}'));

      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<key>GADApplicationIdentifier</key>'));
      expect(plist, contains(r'<string>$(ADMOB_APP_ID)</string>'));

      for (final f in [
        'ios/Flutter/Debug.xcconfig',
        'ios/Flutter/Release.xcconfig',
      ]) {
        expect(File(f).readAsStringSync(), contains('#include "AdMob.xcconfig"'),
            reason: '$f does not include the AdMob id');
      }
    });
  });

  group('the bootstrap refuses instead of erroring', () {
    setUp(() {
      AdsInit.adsReady.value = false;
      AdsInit.error = null;
    });

    test('an unconfigured build turns ads off and never touches the SDK',
        () async {
      var asked = false;
      var initialised = false;
      final state = await AdsInit.start(
        configured: false,
        askConsent: () async {
          asked = true;
          return true;
        },
        initialize: () async {
          initialised = true;
        },
      );
      expect(state, AdsState.unconfigured);
      expect(asked, isFalse);
      expect(initialised, isFalse);
      expect(AdsInit.adsReady.value, isFalse);
    });

    test('an initialize that fails leaves ads off and records why', () async {
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => true,
        initialize: () async => throw StateError('Missing application ID'),
      );
      expect(state, AdsState.initFailed);
      expect(AdsInit.adsReady.value, isFalse);
      expect(AdsInit.error, contains('Missing application ID'));
      expect(AdsInit.logLine, contains('initFailed'));
    });

    test('consent refused keeps ads off', () async {
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => false,
        initialize: () async {},
      );
      expect(state, AdsState.consentDenied);
      expect(AdsInit.adsReady.value, isFalse);
    });

    test('a consent call that throws and holds no stored consent keeps ads off',
        () async {
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => throw StateError('no network'),
        canRequestAds: () async => false,
        initialize: () async {},
      );
      expect(state, AdsState.consentDenied);
      expect(AdsInit.error, contains('no network'));
      expect(AdsInit.adsReady.value, isFalse);
    });

    test('a consent update that errors still serves when the SDK holds consent',
        () async {
      var initialised = false;
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => throw StateError('consent 3: timeout'),
        canRequestAds: () async => true,
        initialize: () async {
          initialised = true;
        },
      );
      expect(state, AdsState.ready,
          reason: 'Google says to check canRequestAds() when consent gathering '
              'errors, not to assume no consent');
      expect(initialised, isTrue);
      expect(AdsInit.adsReady.value, isTrue);
      expect(AdsInit.error, contains('consent 3'));
    });

    test('SKAdNetwork items are declared for iOS attribution', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<key>SKAdNetworkItems</key>'));
      expect(plist, contains('cstr6suwn9.skadnetwork'),
          reason: "Google's own SKAdNetwork id is missing");
      expect('SKAdNetworkIdentifier'.allMatches(plist).length,
          greaterThanOrEqualTo(49));
      // No App Tracking Transparency in this fleet: the SDK asks for
      // non-personalised ads only, so the prompt's usage description must not
      // come back. This line used to require it; the 19 Dec sweep removed the
      // prompt, and the compliance scan fails the build if either returns.
      expect(plist, isNot(contains('<key>NSUserTrackingUsageDescription</key>')),
          reason: 'an ATT usage description here would be a tracking prompt the '
              'fleet standard forbids');
    });

    test('consent then a successful initialize turns ads on', () async {
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => true,
        initialize: () async {},
      );
      expect(state, AdsState.ready);
      expect(AdsInit.adsReady.value, isTrue);
      expect(AdsInit.logLine, 'AdsInit: ready');
    });

    test('all five formats are actually shown, not only configured', () {
      String src(String p) => File(p).readAsStringSync();
      // Banner above the bottom bar.
      expect(src('lib/app.dart'), contains('BannerAdBar()'));
      // Interstitial at a natural break, rewarded opt-in entry.
      expect(src('lib/features/quiz/results_page.dart'),
          contains('maybeShowInterstitial'));
      expect(src('lib/features/home/home_page.dart'),
          contains('RewardedUnlockCard'));
      // Native in a list, labelled as an ad.
      expect(src('lib/features/home/home_page.dart'), contains('NativeAdCard'));
      expect(src('lib/core/ads/native_ad_card.dart'), contains('NativeAd('));
      expect(src('lib/core/ads/native_ad_card.dart'), contains('adLabel'));
      // App-open on return from background, never cold start.
      expect(src('lib/core/ads/fullscreen_ads.dart'), contains('AppOpenAd.load'));
      expect(src('lib/app.dart'), contains('maybeShowAppOpen'));
      expect(src('lib/app.dart'), contains('AppLifecycleState.resumed'));
    });

    test('native main asset renders in MediaView, not ImageView', () {
      String src(String p) => File(p).readAsStringSync();
      // AdMob validator: "MediaView not used for main image or video asset".
      expect(src('lib/core/ads/native_ad_card.dart'),
          contains("factoryId: 'listTile'"));
      expect(
          src('android/app/src/main/res/layout/native_ad_layout.xml'),
          contains('com.google.android.gms.ads.nativead.MediaView'));
      final factory = src(
          'android/app/src/main/kotlin/com/roidnet/awscloudpractitioner/'
          'ListTileNativeAdFactory.kt');
      expect(factory, contains('adView.mediaView = mediaView'));
      expect(factory, contains('mediaView.mediaContent'));
      expect(
          src('android/app/src/main/kotlin/com/roidnet/awscloudpractitioner/'
              'MainActivity.kt'),
          contains('registerNativeAdFactory'));
      final ios = src('ios/Runner/AppDelegate.swift');
      expect(ios, contains('MediaView()'));
      expect(ios, contains('adView.mediaView = mediaView'));
      expect(ios, contains('registerNativeAdFactory'));
    });

    test('the WhatsApp number is never displayed as text', () {
      final section =
          File('lib/core/widgets/roidnet_settings_section.dart')
              .readAsStringSync();
      expect(section, isNot(contains('Text(AppConfig.whatsappNumber')),
          reason: 'WhatsApp button only, no written number (2026-12-15)');
    });

  });
}

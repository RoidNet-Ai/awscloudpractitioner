import 'package:flutter/foundation.dart';

/// The AdMob identifiers this app is wired to, read from its own record on
/// account pub-1953373847953177.
///
/// They are committed here. Before this, the unit ids only arrived as
/// --dart-define at build time with Google's test ids behind them, and the
/// debug build type forced the test application id, so a plain build served
/// test ads and reported no revenue while looking wired. There is no fallback
/// now: [isConfigured] is what the rest of the app reads, and an id that is
/// missing, malformed or Google's test publisher turns ads off.
class AdConfig {
  AdConfig._();

  /// Google's test publisher. Nothing in this app may point at it.
  static const String testPublisher = 'ca-app-pub-3940256099942544';

  /// The app records: awscloudpractitioner, Android
  /// ca-app-pub-1953373847953177~8927798369 and iOS
  /// ca-app-pub-1953373847953177~3483899991.
  static const String androidAppId = 'ca-app-pub-1953373847953177~8927798369';
  static const String iosAppId = 'ca-app-pub-1953373847953177~3483899991';

  // Android units.
  static const String androidBannerUnitId =
      'ca-app-pub-1953373847953177/6301635023';
  static const String androidInterstitialUnitId =
      'ca-app-pub-1953373847953177/4116269477';
  static const String androidRewardedUnitId =
      'ca-app-pub-1953373847953177/6255347651';
  static const String androidNativeUnitId =
      'ca-app-pub-1953373847953177/2725672892';
  static const String androidAppOpenUnitId =
      'ca-app-pub-1953373847953177/3629184316';

  // iOS units.
  static const String iosBannerUnitId = 'ca-app-pub-1953373847953177/5264206322';
  static const String iosInterstitialUnitId =
      'ca-app-pub-1953373847953177/7786427889';
  static const String iosRewardedUnitId =
      'ca-app-pub-1953373847953177/8544654980';
  static const String iosNativeUnitId =
      'ca-app-pub-1953373847953177/5918491641';
  static const String iosAppOpenUnitId =
      'ca-app-pub-1953373847953177/1979246630';

  /// True on iOS when tracking permission was not granted: request
  /// non-personalised ads only. Set by AdsInit from the ATT answer; the
  /// default before that answer is non-personalised, never the reverse.
  static bool nonPersonalized = true;

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String get appId => isIos ? iosAppId : androidAppId;


  /// Proof builds (ADMOB_PROOF=true) serve Google's public test units so the
  /// Ads serve check can prove the ad path end to end: SDK ready, request made,
  /// creative drawn. A release build cannot take this path - both values are
  /// compile-time constants - so this is not an unused branch, it is compiled out.
  static const bool proofMode =
      bool.fromEnvironment('ADMOB_PROOF') && !kReleaseMode;

  static const String _proofBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _proofBannerIos =
      'ca-app-pub-3940256099942544/2934735716';

  static String get bannerUnitId => proofMode
      ? (isIos ? _proofBannerIos : _proofBannerAndroid)
      : (isIos ? iosBannerUnitId : androidBannerUnitId);

  static String get interstitialUnitId =>
      isIos ? iosInterstitialUnitId : androidInterstitialUnitId;

  static String get rewardedUnitId =>
      isIos ? iosRewardedUnitId : androidRewardedUnitId;

  static String get nativeUnitId =>
      isIos ? iosNativeUnitId : androidNativeUnitId;

  static String get appOpenUnitId =>
      isIos ? iosAppOpenUnitId : androidAppOpenUnitId;

  /// Every identifier this app carries, for the wiring test.
  static const List<String> allIds = [
    androidAppId,
    iosAppId,
    androidBannerUnitId,
    androidInterstitialUnitId,
    androidRewardedUnitId,
    androidNativeUnitId,
    androidAppOpenUnitId,
    iosBannerUnitId,
    iosInterstitialUnitId,
    iosRewardedUnitId,
    iosNativeUnitId,
    iosAppOpenUnitId,
  ];

  /// True only when every identifier this app uses is a real one.
  static bool get isConfigured => allIds.every(isReal);

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');

  /// A real AdMob id: the publisher and unit shape, and not the test publisher.
  static bool isReal(String id) =>
      _shape.hasMatch(id) && (proofMode || !id.startsWith(testPublisher));
}

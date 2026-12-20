import '../ads/ad_config.dart';

/// Central app configuration. All app-wide values flow through here;
/// nothing is hardcoded in widgets.
class AppConfig {
  AppConfig._();

  // Identity
  static const String packageName = 'com.roidnet.awscloudpractitioner';
  static const String packageSuffix = 'awscloudpractitioner';
  static const String appName = 'AWS Cloud Practitioner';
  static const String storeTitle = 'AWS Cloud Practitioner 2027';
  static const String developerName = 'RoidNet';

  // Monetization: AdMob banner, rewarded and interstitial; IDs in
  // core/ads/ad_config.dart. Free tier is the fleet rule: 35% of every
  // domain, capped at 100 open questions per domain (see
  // core/billing/free_tier.dart). It applies whether or not billing is
  // configured: without a RevenueCat key the free share stays open and the
  // paid share stays locked (fail-closed).
  static const int freePercent = 35;
  static const int freeCapPerDomain = 100;

  /// Questions one rewarded ad opens in the same domain, for that day.
  static const int rewardedUnlockCount = 10;

  /// Rewarded grants one domain may pay out in one day.
  static const int rewardedGrantsPerDomainPerDay = 3;
  static bool get adsEnabled => AdConfig.isConfigured;
  static const bool iapEnabled = true;

  // Links (all external links carry UTM tracking).
  static const String website =
      'https://roidnet.com/?utm_source=$packageSuffix';
  static const String whatsapp =
      'https://wa.me/963933025098?utm_source=$packageSuffix';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';

  // Exam rules
  static const double passScore = 0.7; // study bar near the real 700/1000 scaled score
  static const int examTimePerQuestionSec = 83;

  /// The published shape of the real paper: 65 questions in 90 minutes, of
  /// which 50 are scored and 15 are unscored and never identified
  /// (aws.amazon.com/certification/certified-cloud-practitioner/ and the CLF-C02
  /// exam guide). The short mocks stay for daily practice; this one is the
  /// paper a student has to sit before the exam.
  static const int fullMockQuestionCount = 65;
  static const int fullMockScoredCount = 50;
  static const int fullMockUnscoredCount = 15;
  static const int fullMockDurationSec = 90 * 60;

  /// Debug-only clock override, set from the seeded preferences so an emulator
  /// run can prove the countdown and the auto-submit without sitting ninety
  /// minutes. Read under kDebugMode only, in main(), and never written in a
  /// release build: the production constant above is what ships.
  static int? debugExamClockSec;

  /// Domain share of the scored content, in manifest order: 24/30/34/12.
  static const List<double> domainWeights = [0.24, 0.30, 0.34, 0.12];

  /// The challenge badge rule, stated in the tile's copy in three languages:
  /// a challenge run at this score, this many times.
  static const int badgeScorePct = 90;
  static const int badgeRuns = 2;

  // Smart practice sizes. Each tile names its number in three languages, so the
  // count lives here and a test keeps those sentences honest: change a size and
  // the sentence that quotes it has to change with it.
  static const int randomMixCount = 20;
  static const int challengeCount = 20;
  static const int diagnosticCount = 30;
  static const int hardestCount = 20;

  // Daily goal options (questions/day)
  static const List<int> dailyGoalOptions = [10, 20, 30];
  static const int defaultDailyGoal = 20;

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static const bool isReligiousApp = false;
  static const String feedbackCollection = 'feedback';
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  /// WhatsApp for custom-app development inquiries, shown in Settings.
  static const String whatsappNumber = '+963933025098';

  /// The store contact phone (Play / App Store listing contact).
  static const String contactPhone = '+905510185488';
  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final waName = appName;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($waName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I am coming from ($waName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }
}

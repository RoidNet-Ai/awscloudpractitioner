import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../state/app_state.dart';

/// RevenueCat public SDK keys are passed at build time, for example
/// `--dart-define=RC_ANDROID_KEY=goog_xxx --dart-define=RC_IOS_KEY=appl_xxx`.
/// Without a key, or when RevenueCat fails, the gate fails closed: the free
/// share of every domain stays open and the paid share stays locked, unless
/// a cached entitlement from an earlier purchase says this user is Pro.
/// A build without keys must never hand out the paid app for free.
class BillingConfig {
  BillingConfig._();

  static const String androidKey = String.fromEnvironment('RC_ANDROID_KEY');
  static const String iosKey = String.fromEnvironment('RC_IOS_KEY');

  /// Entitlement identifier configured in RevenueCat.
  static const String entitlement = 'pro';

  /// Offering identifier of the one-time welcome offer (optional).
  static const String welcomeOffering = 'welcome';

  static String get apiKey {
    if (kIsWeb) return '';
    return defaultTargetPlatform == TargetPlatform.iOS ? iosKey : androidKey;
  }

  /// Store product ids follow com.roidnet.awscloudpractitioner.`<product>`. Matching is done
  /// with "contains" because Google appends the base plan to subscription ids.
  static const String weekly = 'pro_weekly';
  static const String monthly = 'pro_monthly';
  static const String yearly = 'pro_yearly';
  static const String yearlyDiscount = 'pro_yrdisc';
  static const String lifetime = 'pro_lifetime';
  static const String lifetimeDiscount = 'pro_lifetime_discount';

  /// The current offering, in display order.
  static const List<String> currentProducts = [weekly, monthly, yearly, lifetime];

  /// The one-time welcome offering, in display order.
  static const List<String> welcomeProducts = [yearlyDiscount, lifetimeDiscount];

  /// Every product, longest id first: matching is by "contains" (Google
  /// appends the base plan), and pro_lifetime is a substring of
  /// pro_lifetime_discount, so the discount ids must be tried first.
  static const List<String> allProducts = [
    lifetimeDiscount,
    yearlyDiscount,
    weekly,
    monthly,
    yearly,
    lifetime,
  ];

  /// US fallback prices from the competitor study, shown only when the store
  /// has not answered yet. The store's own price always wins when it loads.
  static const Map<String, String> fallbackPrices = {
    weekly: r'$4.99',
    monthly: r'$9.99',
    yearly: r'$39.99',
    yearlyDiscount: r'$24.99',
    lifetime: r'$49.99',
    lifetimeDiscount: r'$29.99',
  };
}

class BillingState {
  const BillingState({
    this.configured = false,
    this.pro = false,
    this.current,
    this.welcome,
    this.loading = false,
    this.error,
  });

  final bool configured;
  final bool pro;
  final Offering? current;
  final Offering? welcome;
  final bool loading;
  final String? error;

  /// True when free-tier limits and paywalls apply. Fail-closed: an
  /// unconfigured or failed billing setup still gates, because [pro] is
  /// only ever true from a cached or freshly confirmed entitlement.
  bool get gating => !pro;

  BillingState copyWith({
    bool? configured,
    bool? pro,
    Offering? current,
    Offering? welcome,
    bool? loading,
    String? error,
    bool clearError = false,
  }) =>
      BillingState(
        configured: configured ?? this.configured,
        pro: pro ?? this.pro,
        current: current ?? this.current,
        welcome: welcome ?? this.welcome,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class BillingNotifier extends Notifier<BillingState> {
  static const _proKey = 'pro_cached';

  @override
  BillingState build() {
    final prefs = ref.watch(prefsProvider);
    Future.microtask(_init);
    return BillingState(pro: prefs.getBool(_proKey) ?? false);
  }

  Future<void> _init() async {
    final key = BillingConfig.apiKey;
    if (key.isEmpty) return;
    try {
      await Purchases.configure(PurchasesConfiguration(key));
      state = state.copyWith(configured: true);
      Purchases.addCustomerInfoUpdateListener(_apply);
      _apply(await Purchases.getCustomerInfo());
      await refreshOfferings();
    } catch (_) {
      state = state.copyWith(error: 'init');
    }
  }

  /// Subscriptions and lifetime are decided by the "pro" entitlement, which
  /// RevenueCat expires for auto-renewing subscriptions.
  void _apply(CustomerInfo info) {
    final pro = info.entitlements.active.containsKey(BillingConfig.entitlement);
    ref.read(prefsProvider).setBool(_proKey, pro);
    state = state.copyWith(pro: pro);
  }

  Future<void> refreshOfferings() async {
    if (!state.configured) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final offerings = await Purchases.getOfferings();
      state = state.copyWith(
        current: offerings.current,
        welcome: offerings.all[BillingConfig.welcomeOffering],
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false, error: 'offerings');
    }
  }

  /// Returns true when the purchase unlocked pro.
  Future<bool> buy(Package package) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _apply(result.customerInfo);
      state = state.copyWith(loading: false);
      return state.pro;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      state = state.copyWith(
        loading: false,
        error: code == PurchasesErrorCode.purchaseCancelledError
            ? null
            : 'purchase',
      );
      return false;
    }
  }

  Future<bool> restore() async {
    if (!state.configured) return false;
    state = state.copyWith(loading: true, clearError: true);
    try {
      _apply(await Purchases.restorePurchases());
      state = state.copyWith(loading: false);
      return state.pro;
    } on PlatformException {
      state = state.copyWith(loading: false, error: 'restore');
      return false;
    }
  }
}

final billingProvider =
    NotifierProvider<BillingNotifier, BillingState>(BillingNotifier.new);

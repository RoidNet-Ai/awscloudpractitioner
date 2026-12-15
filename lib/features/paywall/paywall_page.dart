import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../core/ads/fullscreen_ads.dart';
import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/digits.dart';
import '../../core/l10n/money.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';

/// Where the paywall was opened from. Only used to pick the headline.
enum PaywallSource { onboarding, result, limit, settings }

class PaywallArgs {
  const PaywallArgs({
    this.source = PaywallSource.settings,
    this.welcome = false,
    this.domainId = '',
    this.domainTotal = 0,
  });
  final PaywallSource source;
  final bool welcome;

  /// The domain the user hit the free limit in, when known: the paywall then
  /// also offers the rewarded unlock for that domain.
  final String domainId;
  final int domainTotal;
}

class PaywallPage extends ConsumerStatefulWidget {
  const PaywallPage({super.key, required this.args});
  final PaywallArgs args;

  @override
  ConsumerState<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends ConsumerState<PaywallPage> {
  String? _selected;

  List<String> get _order => widget.args.welcome
      ? BillingConfig.welcomeProducts
      : BillingConfig.currentProducts;

  String? _kind(Package p) {
    final id = p.storeProduct.identifier;
    // Longest id first: pro_lifetime is a substring of pro_lifetime_discount.
    for (final k in BillingConfig.allProducts) {
      if (id.contains(k)) return k;
    }
    return null;
  }

  Map<String, Package> _packages(Offering? o) {
    final out = <String, Package>{};
    if (o == null) return out;
    for (final p in o.availablePackages) {
      final k = _kind(p);
      if (k != null) out[k] = p;
    }
    return out;
  }

  String _defaultKind(Map<String, Package> pk) {
    final w = ref.read(progressProvider).testWindow;
    if ((w == 'soon' || w == 'month') && pk.containsKey(BillingConfig.monthly)) {
      return BillingConfig.monthly;
    }
    if (pk.containsKey(BillingConfig.yearlyDiscount)) {
      return BillingConfig.yearlyDiscount;
    }
    if (pk.containsKey(BillingConfig.yearly)) return BillingConfig.yearly;
    return pk.keys.isEmpty ? '' : pk.keys.first;
  }

  Future<void> _close() async {
    final billing = ref.read(billingProvider);
    final progress = ref.read(progressProvider);
    final notifier = ref.read(progressProvider.notifier);
    // One-time welcome offer when the first paywall is closed.
    if (!widget.args.welcome &&
        !progress.welcomeShown &&
        billing.welcome != null &&
        billing.welcome!.availablePackages.isNotEmpty) {
      await notifier.markPaywall(welcome: true);
      if (!mounted) return;
      context.pushReplacement('/paywall',
          extra: PaywallArgs(
            source: widget.args.source,
            welcome: true,
            domainId: widget.args.domainId,
            domainTotal: widget.args.domainTotal,
          ));
      return;
    }
    if (mounted) context.pop();
  }

  /// A per-period figure the app works out itself, so it is marked approximate and
  /// formatted through the currency: the decimals come from the currency (yen has
  /// none, the Kuwaiti dinar has three) and the digits from the locale. See
  /// lib/core/l10n/money.dart.
  String _derived(BuildContext context, Package p, int periods) {
    final sp = p.storeProduct;
    return formatMoney(sp.price / periods, sp.currencyCode,
        Localizations.localeOf(context).toString(),
        approximate: true);
  }

  String _perWeek(BuildContext context, Package p) =>
      context.tr('perWeek', {'price': _derived(context, p, 52)});

  String _perMonth(BuildContext context, Package p) =>
      context.tr('perMonth', {'price': _derived(context, p, 12)});

  @override
  Widget build(BuildContext context) {
    final billing = ref.watch(billingProvider);
    final offering = widget.args.welcome ? billing.welcome : billing.current;
    final pk = _packages(offering);
    final theme = Theme.of(context);
    if (billing.pro) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && context.canPop()) context.pop();
      });
    }
    if (_selected == null || !pk.containsKey(_selected)) {
      _selected = _defaultKind(pk);
    }
    final sel = pk[_selected];
    final headline = switch (widget.args.source) {
      PaywallSource.limit => context.tr('paywallLimitTitle'),
      PaywallSource.result => context.tr('paywallResultTitle'),
      _ => context.tr('paywallTitle'),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: context.tr('close'),
            icon: const Icon(Icons.close),
            onPressed: _close,
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              if (widget.args.welcome)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Chip(label: Text(context.tr('welcomeOffer'))),
                ),
              Text(headline, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(context.tr('paywallSub'), style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              for (final k in [
                'paywallB1',
                'paywallB2',
                'paywallB3',
                'paywallB4',
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle,
                          color: theme.colorScheme.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(context.tr(k))),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              if (pk.isEmpty) ...[
                // The store has not answered (offline, or no RevenueCat key
                // in this build). Show the study prices as a fallback so
                // the offer is still readable; nothing here is purchasable
                // until a real package loads.
                for (final k in _order)
                  _PlanCard(
                    selected: false,
                    onTap: () {},
                    title: context.tr('plan_$k'),
                    price: localizeDigits(
                        BillingConfig.fallbackPrices[k] ?? '',
                        Localizations.localeOf(context).languageCode),
                    note: switch (k) {
                      BillingConfig.lifetime ||
                      BillingConfig.lifetimeDiscount =>
                        context.tr('planLifetimeNote'),
                      BillingConfig.weekly => context.tr('planRenewsWeekly'),
                      BillingConfig.monthly => context.tr('planRenewsMonthly'),
                      _ => context.tr('planRenewsYearly'),
                    },
                    badge: k == BillingConfig.yearly ||
                            k == BillingConfig.yearlyDiscount
                        ? context.tr('planRecommended')
                        : null,
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      if (billing.loading)
                        const CircularProgressIndicator()
                      else ...[
                        Text(context.tr('plansUnavailable'),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: () => ref
                              .read(billingProvider.notifier)
                              .refreshOfferings(),
                          child: Text(context.tr('retry')),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else
                for (final k in _order)
                  if (pk.containsKey(k))
                    _PlanCard(
                      selected: _selected == k,
                      onTap: () => setState(() => _selected = k),
                      title: context.tr('plan_$k'),
                      // The store's code stays as returned; the amount follows
                      // the reader's digits (rule in lib/core/l10n/digits.dart).
                      price: localizeDigits(
                          pk[k]!.storeProduct.priceString,
                          Localizations.localeOf(context).languageCode),
                      note: switch (k) {
                        BillingConfig.yearly ||
                        BillingConfig.yearlyDiscount =>
                          '${_perWeek(context, pk[k]!)}  ·  ${_perMonth(context, pk[k]!)}',
                        BillingConfig.lifetime ||
                        BillingConfig.lifetimeDiscount =>
                          context.tr('planLifetimeNote'),
                        BillingConfig.weekly => context.tr('planRenewsWeekly'),
                        _ => context.tr('planRenewsMonthly'),
                      },
                      badge: k == BillingConfig.yearly ||
                              k == BillingConfig.yearlyDiscount
                          ? context.tr('planRecommended')
                          : null,
                    ),
              const SizedBox(height: 12),
              if (sel != null)
                FilledButton(
                  onPressed: billing.loading
                      ? null
                      : () async {
                          final ok =
                              await ref.read(billingProvider.notifier).buy(sel);
                          if (ok && context.mounted && context.canPop()) context.pop();
                        },
                  child: Text(
                    _kind(sel) == BillingConfig.yearly &&
                            sel.storeProduct.introductoryPrice != null
                        ? context.tr('ctaTrial')
                        : context.tr('ctaContinue'),
                  ),
                ),
              if (billing.error == 'purchase' || billing.error == 'restore')
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(context.tr('purchaseFailed'),
                      style: TextStyle(color: theme.colorScheme.error)),
                ),
              TextButton(
                onPressed: billing.loading
                    ? null
                    : () => ref.read(billingProvider.notifier).restore(),
                child: Text(context.tr('restorePurchases')),
              ),
              // Nothing selectable means nothing is being offered, so no legal
              // line belongs on the screen. It used to fall through to the
              // one-off wording, which told a user looking at an error message
              // that they were being charged once.
              Text(
                sel != null &&
                        (_kind(sel) == BillingConfig.lifetime ||
                            _kind(sel) == BillingConfig.lifetimeDiscount)
                    ? context.tr('legalOneOff')
                    : context.tr('legalSub'),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => launchUrl(
                      Uri.parse(AppConfig.termsOfUseUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text(context.tr('termsOfUse')),
                  ),
                  TextButton(
                    onPressed: () => launchUrl(
                      Uri.parse(AppConfig.privacyPolicyUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text(context.tr('privacyPolicy')),
                  ),
                ],
              ),
              if (widget.args.domainId.isNotEmpty &&
                  widget.args.domainTotal > 0 &&
                  ref.watch(progressProvider).rewardedGrantsLeft(
                          widget.args.domainId) >
                      0)
                OutlinedButton.icon(
                  icon: const Icon(Icons.ondemand_video_outlined),
                  label: Text(context.tr('rewardedButton',
                      {'n': '${AppConfig.rewardedUnlockCount}'})),
                  onPressed: () async {
                    final earned = await FullScreenAds.showRewarded();
                    if (!context.mounted) return;
                    if (!earned) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(context.tr('rewardedUnavailable'))));
                      return;
                    }
                    final granted = await ref
                        .read(progressProvider.notifier)
                        .grantRewarded(
                            widget.args.domainId, widget.args.domainTotal);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(context
                            .tr('rewardedDone', {'n': '$granted'}))));
                    if (context.canPop()) context.pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.selected,
    required this.onTap,
    required this.title,
    required this.price,
    required this.note,
    this.badge,
  });
  final bool selected;
  final VoidCallback onTap;
  final String title;
  final String price;
  final String note;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? cs.primaryContainer : cs.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
              color: selected ? cs.primary : Colors.transparent, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: cs.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                            child: Text(title,
                                style: Theme.of(context).textTheme.titleMedium)),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                                color: cs.primary,
                                borderRadius: BorderRadius.circular(8)),
                            child: Text(badge!,
                                style: TextStyle(
                                    color: cs.onPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ]),
                      const SizedBox(height: 2),
                      Text(note, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                Text(price, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows the paywall once after the first practice result, and nothing
/// otherwise. Place it inside a results screen.
class FirstResultPaywallTrigger extends ConsumerStatefulWidget {
  const FirstResultPaywallTrigger({super.key});

  @override
  ConsumerState<FirstResultPaywallTrigger> createState() => _FrtState();
}

class _FrtState extends ConsumerState<FirstResultPaywallTrigger> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1800), () async {
      if (!mounted) return;
      final billing = ref.read(billingProvider);
      final progress = ref.read(progressProvider);
      // One automatic paywall in total: if the post-onboarding one already
      // showed, a result never shows another.
      if (!billing.gating ||
          progress.resultPaywallShown ||
          progress.firstPaywallShown) {
        return;
      }
      await ref
          .read(progressProvider.notifier)
          .markPaywall(result: true, first: true);
      if (!mounted) return;
      context.push('/paywall',
          extra: const PaywallArgs(source: PaywallSource.result));
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

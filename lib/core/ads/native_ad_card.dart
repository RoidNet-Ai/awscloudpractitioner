import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../billing/billing.dart';
import '../l10n/strings.dart';
import 'ad_config.dart';
import 'ads_init.dart';

/// A native ad inside a list, clearly labelled as an ad. Collapses to
/// nothing until an ad has actually loaded, and never shows for Pro.
class NativeAdCard extends ConsumerStatefulWidget {
  const NativeAdCard({super.key});

  @override
  ConsumerState<NativeAdCard> createState() => _NativeAdCardState();
}

class _NativeAdCardState extends ConsumerState<NativeAdCard> {
  NativeAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  void _load() {
    if (_requested || kIsWeb) return;
    _requested = true;
    final ad = NativeAd(
      adUnitId: AdConfig.nativeUnitId,
      request: AdRequest(nonPersonalizedAds: AdConfig.nonPersonalized),
      // Own native layout (Android MediaView / iOS GADMediaView for the
      // main image/video asset, AdMob validator requirement).
      factoryId: 'listTile',
      listener: NativeAdListener(
        onAdLoaded: (_) {
          debugPrint('${AdsInit.logTag}: native loaded');
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('${AdsInit.logTag}: native ${error.code} ${error.message}');
          ad.dispose();
        },
      ),
    );
    _ad = ad;
    debugPrint('${AdsInit.logTag}: native requesting ${AdConfig.nativeUnitId}');
    ad.load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pro = ref.watch(billingProvider).pro;
    if (pro || !AdConfig.isConfigured) return const SizedBox.shrink();
    return ValueListenableBuilder<bool>(
      valueListenable: AdsInit.adsReady,
      builder: (context, ready, _) {
        if (!ready) return const SizedBox.shrink();
        if (!_loaded) {
          _load();
          return const SizedBox.shrink();
        }
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Text(
                  context.tr('adLabel'),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              SizedBox(height: 320, child: AdWidget(ad: _ad!)),
            ],
          ),
        );
      },
    );
  }
}

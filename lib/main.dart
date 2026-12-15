import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ads/ads_init.dart';
import 'core/config/app_config.dart';
import 'core/reminders/reminders.dart';
import 'core/state/app_state.dart';

Future<void> main() async {
  // Nothing before runApp may take the app down: every optional init
  // (prefs counter, review prompt, reminders, ads, billing) is best-effort
  // and guarded, and uncaught async errors are logged, not fatal. Paid
  // content stays fail-closed in billing regardless of init failures.
  runZonedGuarded(_bootstrap, (error, stack) {
    debugPrint('uncaught async error (non-fatal): $error');
  });
}

Future<void> _bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError (non-fatal): ${details.exception}');
  };
  final prefs = await SharedPreferences.getInstance();
  // Debug-only exam clock: an emulator run can shorten the clock through the
  // seeded preferences, so the countdown and the auto-submit are provable on a
  // device without sitting the full paper. Guarded by kDebugMode, so a release
  // build cannot reach it and keeps AppConfig.fullMockDurationSec.
  if (kDebugMode) {
    AppConfig.debugExamClockSec = prefs.getInt('debug_exam_clock_sec');
  }

  // Smart review prompt: on the 2nd open, 3 seconds after launch.
  var opens = 0;
  try {
    opens = (prefs.getInt('open_count') ?? 0) + 1;
    await prefs.setInt('open_count', opens);
  } catch (_) {}
  if (opens == 2) {
    Future.delayed(const Duration(seconds: 3), () async {
      try {
        final r = InAppReview.instance;
        if (await r.isAvailable()) await r.requestReview();
      } catch (_) {
        // Review prompt is best-effort only.
      }
    });
  }

  // Re-apply the opt-in study reminder (follows time-zone changes). Best effort.
  try {
    await Reminders.refresh(prefs);
  } catch (_) {}

  // Consent and the ads SDK run beside the first frame, never in front of it.
  // start() awaits every step and does not throw: a build that cannot
  // initialise ads runs with them off instead of taking the app down.
  // The SDK is named here and nowhere else: one place starts it, behind the
  // flag, and AdsInit owns the consent, the await and the failure states.
  if (AppConfig.adsEnabled) {
    unawaited(
      AdsInit.start(initialize: () => MobileAds.instance.initialize())
          .catchError((Object e) {
        debugPrint('AdsInit failed (non-fatal): $e');
        return AdsState.initFailed;
      }),
    );
  }

  runApp(ProviderScope(
    overrides: [prefsProvider.overrideWithValue(prefs)],
    child: const CdlPrepApp(),
  ));
}

import 'package:awscloudpractitioner/core/ads/fullscreen_ads.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

/// The interstitial is gated on the session having run 90 seconds, and the
/// gate used to be a comparison inside a function that cannot run in a test:
/// [_ready] needs the ad SDK, so nothing ever reached the line. Under a fixed
/// clock the comparison is also always zero, which closes the gate forever
/// without failing anything.
void main() {
  final start = DateTime(2026, 12, 15, 9);

  test('the gate is shut before ninety seconds and open at ninety', () {
    expect(FullScreenAds.pastFirstGate(start, start), isFalse);
    expect(
        FullScreenAds.pastFirstGate(
            start.add(const Duration(seconds: 89)), start),
        isFalse,
        reason: 'an interstitial inside the first 90 seconds nags');
    expect(
        FullScreenAds.pastFirstGate(
            start.add(const Duration(seconds: 90)), start),
        isTrue,
        reason: 'the gate never opens, so no interstitial can ever show');
  });

  test('the gate reads the clock it is given, so a test can advance it', () {
    var now = start;
    final advancing = Clock(() => now);
    expect(withClock(advancing, () => FullScreenAds.pastFirstGate(clock.now(), start)),
        isFalse);
    now = start.add(const Duration(minutes: 2));
    expect(withClock(advancing, () => FullScreenAds.pastFirstGate(clock.now(), start)),
        isTrue);
  });
}

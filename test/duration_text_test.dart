import 'package:awscloudpractitioner/core/l10n/duration.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the Arabic duration uses the four counted forms', () {
    // One, two, few and many are four different words in Arabic, not one word
    // with four numbers in front of it. Pinned here because the results card
    // builds the phrase in code rather than in the string table.
    expect(durationText(60, 'ar'), 'دقيقة واحدة');
    expect(durationText(120, 'ar'), 'دقيقتان');
    expect(durationText(180, 'ar'), '٣ دقائق');
    expect(durationText(660, 'ar'), '١١ دقيقة');
    expect(durationText(95, 'ar'), 'دقيقة واحدة و٣٥ ثانية');
    expect(durationText(45, 'ar'), '٤٥ ثانية');
    expect(durationText(0, 'ar'), '٠ ثانية');
  });

  test('the other locales spell the units out too', () {
    expect(durationText(95, 'en'), '1 minute 35 seconds');
    expect(durationText(180, 'en'), '3 minutes');
    expect(durationText(95, 'es'), '1 minuto 35 segundos');
    expect(durationText(180, 'es'), '3 minutos');
  });
}

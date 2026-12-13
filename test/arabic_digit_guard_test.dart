// The fleet rule for numerals: an Arabic screen writes ٠١٢٣٤٥٦٧٨٩, except inside a
// Latin name, where a numeral is part of the name and stays exactly as written
// (SHA-256, TLS 1.2, 802.1X). A candidate searches for SHA-256 and meets it on the
// exam paper, so rendering it SHA-٢٥٦ makes the app look translated.
//
// A price is the case the two rules collide on: "USD 1.15" and "TLS 1.2" have the
// same shape. The ruling of 2026-12-13 is that the amount is ours to present and the
// currency code is the store's, so the amount converts and the code does not. Both
// cases are pinned here so the next person does not re-litigate it in a screenshot.
import 'package:flutter_test/flutter_test.dart';

import 'package:awscloudpractitioner/core/l10n/digits.dart';

void main() {
  test('a numeral inside a Latin name stays Latin', () {
    expect(toArabicDigits('SHA-256'), 'SHA-256');
    expect(toArabicDigits('TLS 1.2'), 'TLS 1.2');
    expect(toArabicDigits('802.1X'), '802.1X');
    expect(toArabicDigits('IPv4 and Base64'), 'IPv4 and Base64');
  });

  test('prose numerals convert', () {
    // Arabic letters break a Latin run, which is what keeps prose numerals out
    // of the name rule. An English sentence is one run and stays Latin.
    expect(toArabicDigits('المنفذ 443 مفتوح'), 'المنفذ ٤٤٣ مفتوح');
    expect(toArabicDigits('النسبة 83%'), 'النسبة ٨٣٪');
    expect(toArabicDigits('Port 443 is open'), 'Port 443 is open');
    expect(localizeDigits('0/2172', 'ar'), '٠/٢١٧٢');
  });

  test('a price keeps the store code and localises the amount', () {
    expect(localizeDigits('USD 1.15', 'ar'), 'USD ١٫١٥');
    expect(localizeDigits('59.99', 'ar'), '٥٩٫٩٩');
    expect(localizeDigits('TRY 149.00', 'ar'), 'TRY ١٤٩٫٠٠');
    expect(localizeDigits('TLS 1.2', 'ar'), 'TLS 1.2');
    expect(localizeDigits('SHA-256', 'ar'), 'SHA-256');
    expect(localizeDigits('USD 1.15', 'en'), 'USD 1.15');
    expect(localizeDigits('USD 1.15', 'es'), 'USD 1.15');
  });
}

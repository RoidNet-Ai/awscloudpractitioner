import 'digits.dart';

/// The elapsed time as words, in the language the card is drawn in.
///
/// A duration built in code as "1m 35s" cannot be fixed by the string table:
/// tr() converts the digits of what it is handed, but it cannot read "m" and
/// "s" as words to translate, so an Arabic card carried Latin units under an
/// Arabic label. Arabic counts its noun with the number, so the forms for one,
/// two, few and many are spelled out here; test/duration_text_test.dart pins
/// them so this cannot drift silently.
String durationText(int seconds, String lang) {
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  final parts = <String>[
    if (minutes > 0) _count(minutes, lang, 'minute', 'minuto'),
    if (rest > 0 || minutes == 0) _count(rest, lang, 'second', 'segundo'),
  ];
  return parts.join(lang == 'ar' ? ' و' : ' ');
}

String _count(int n, String lang, String en, String es) {
  if (lang == 'ar') {
    final d = localizeDigits('$n', 'ar');
    if (n == 1) return en == 'minute' ? 'دقيقة واحدة' : 'ثانية واحدة';
    if (n == 2) return en == 'minute' ? 'دقيقتان' : 'ثانيتان';
    if (n >= 3 && n <= 10) return en == 'minute' ? '$d دقائق' : '$d ثوانٍ';
    return en == 'minute' ? '$d دقيقة' : '$d ثانية';
  }
  if (lang == 'es') return n == 1 ? '1 $es' : '$n ${es}s';
  return n == 1 ? '1 $en' : '$n ${en}s';
}

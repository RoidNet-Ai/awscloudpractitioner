/// Latin digits everywhere (Muhammad, 2026-12-15): every numeral a user reads
/// is written 0-9 in every language, including Arabic UI, screenshots and store
/// assets. Never Arabic-Indic digits.
///
/// The rule is about Arabic prose, not about names. A numeral inside a Latin
/// name stays exactly as written: SHA-256, TLS 1.2, 802.1X, IPv4, Base64. A
/// candidate types SHA-256 into a search box and meets it on the exam paper,
/// so rendering it SHA-٢٥٦ makes the app look translated and breaks the one
/// thing the explanation is for.
///
/// Nothing here converts a digit: the converter was switched off when the rule
/// landed, and what remains is the name rule it used plus the two entry points
/// the digit-formatter inventory still names.
///
/// A run of space-separated tokens made only of Latin letters, digits and the
/// punctuation names carry. "TLS 1.2" is one run; so is "SHA-256" and
/// "802.1X". Arabic letters break a run, which is what keeps prose numerals
/// outside it.
final _latinRun =
    RegExp(r'[A-Za-z0-9][A-Za-z0-9\-._/+]*(?:[ \t]+[A-Za-z0-9][A-Za-z0-9\-._/+]*)*');
final _hasLetter = RegExp(r'[A-Za-z]');

/// An IP address or CIDR block is an identifier, not a number: 10.0.0.0/8
/// means nothing in Arabic-Indic digits. It has no letter for the name rule to
/// catch, so it needs its own line in the exception list.
final _technicalLiteral = RegExp(r'\d{1,3}(?:\.\d{1,3}){3}(?:/\d{1,2})?');

bool _isProtected(String run) =>
    _hasLetter.hasMatch(run) || _technicalLiteral.hasMatch(run);

/// Switched off with the Latin-digits rule: every digit the app shows is
/// already 0-9, so this returns its input unchanged.
String toArabicDigits(String s) => s;

/// [s] with every Latin name removed, so a test can ask whether a Latin digit
/// is left over outside a name. Uses the same definition of a name as the
/// converter, which is the point: a test with its own idea of a name can pass
/// while the app renders something else.
String withoutLatinNames(String s) =>
    s.replaceAllMapped(_latinRun, (m) => _isProtected(m.group(0)!) ? '' : m.group(0)!);

/// Digits are Latin (0-9) in every language, Arabic included.
String localizeDigits(String s, String languageCode) => s;

/// A date a user reads, spelled out rather than numeric. A slash or ISO date in
/// a right-to-left line is ambiguous: ١٣/١٢/٢٠٢٦ can be read as either day or
/// month first, and the reader has no way to tell. A month name cannot be
/// misread, so every language gets one.
const _monthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];
const _monthsEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsEs = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

/// [iso] (yyyy-mm-dd, or a longer ISO timestamp) as a date with a month name.
String formatDate(String iso, String languageCode) {
  final d = DateTime.tryParse(iso.length > 10 ? iso.substring(0, 10) : iso);
  if (d == null) return localizeDigits(iso, languageCode);
  switch (languageCode) {
    case 'ar':
      final text = '${d.day} ${_monthsAr[d.month - 1]} ${d.year}';
      return localizeDigits(text, languageCode);
    case 'es':
      return '${d.day} ${_monthsEs[d.month - 1]} ${d.year}';
    default:
      return '${_monthsEn[d.month - 1]} ${d.day}, ${d.year}';
  }
}

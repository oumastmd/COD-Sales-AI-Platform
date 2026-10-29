/// Number, money and time formats of the prototype (`fmtNum`, `dh`, `dh2`, `hhmm`, `fmtAt`
/// in prototype/canvas/Main.dc.html), ported as is.
library;

/// No-break space: between a number and its unit, and as thousands separator.
///
/// The prototype groups thousands with U+202F, a glyph missing from the embedded font
/// subsets (Flutter web would then download a fallback font), so U+00A0 is used instead.
const nbsp = '\u00A0';

/// The interface language (`fr` or `ar`). The formats below are plain functions with no `BuildContext`, so the app keeps the
/// language here (`CodApp` sets it); digits stay 0-9 in both languages, in the order of the prototype.
String formatLanguage = 'fr';

/// The locale of the dates and month names written into sentences.
String get textLocale => formatLanguage;

/// `DH` or `درهم`.
String get unitDhText => formatLanguage == 'ar' ? 'درهم' : 'DH';

/// `h` or `س` (hours of a delivery delay).
String get unitHourText => formatLanguage == 'ar' ? 'س' : 'h';
const _minus = '\u2212';
final _thousands = RegExp(r'\B(?=(\d{3})+(?!\d))');

String pad2(int n) => n.toString().padLeft(2, '0');

/// `1 024`, `12 345,50`, `−42`: integers without decimals, other values with two.
String fmtNum(num n) {
  final negative = n < 0;
  final value = n.abs();
  final text = value == value.roundToDouble() ? value.round().toString() : value.toStringAsFixed(2).replaceAll('.', ',');
  final parts = text.split(',');
  parts[0] = parts[0].replaceAllMapped(_thousands, (_) => nbsp);
  return (negative ? _minus : '') + parts.join(',');
}

/// Amount in dirhams: `129 DH`, `1 500 DH`.
String dh(num n) => '${fmtNum(n)}$nbsp$unitDhText';

/// Delivery delay: `24 h`, `72 h`.
String deliveryLabel(int hours) => '$hours$nbsp$unitHourText';

/// Amount in dirhams with two decimals and no grouping: `1,35 DH`.
String dh2(num n) => '${n.toStringAsFixed(2).replaceAll('.', ',')}$nbsp$unitDhText';

/// `0:14`, the length of a voice note or of a video.
String mmss(Duration d) => '${d.inMinutes}:${pad2(d.inSeconds % 60)}';

/// `21:42`.
String hhmm(DateTime t) => '${pad2(t.hour)}:${pad2(t.minute)}';

/// `21/10`.
String dayMonth(DateTime t) => '${pad2(t.day)}/${pad2(t.month)}';

/// `21/10 · 21:42`, as in the order history.
String eventTime(DateTime t) => '${dayMonth(t)} · ${hhmm(t)}';

final _phoneDigits = RegExp(r'^(0[67]\d{8}|212[67]\d{8})$');

/// Normalizes a Moroccan mobile number (`0661234567`, `+212 661 23 45 67`…) to
/// `+212 661 23 45 67`; returns null when it is not 06/07 followed by 8 digits.
String? normalizeMoroccanPhone(String input) {
  final digits = input.replaceAll(RegExp(r'\D'), '');
  if (!_phoneDigits.hasMatch(digits)) return null;
  final local = digits.substring(digits.length - 9);
  return '+212 ${local.substring(0, 3)} ${local.substring(3, 5)} ${local.substring(5, 7)} ${local.substring(7)}';
}

/// `+212661234567` (E.164, as stored) as `+212 661 23 45 67`; anything else is returned as it is.
String formatPhone(String phone) {
  final match = RegExp(r'^\+212(\d{3})(\d{2})(\d{2})(\d{2})$').firstMatch(phone);
  return match == null ? phone : '+212 ${match[1]} ${match[2]} ${match[3]} ${match[4]}';
}

/// A Moroccan mobile number as the seller types it (`0661998877`, `06 61 99 88 77`, `+212 661 99 88 77`) in E.164
/// (`+212661998877`), or null when it is not one (a mobile starts with 5, 6 or 7 after the 0).
String? moroccanMobile(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('00212')) {
    digits = digits.substring(5);
  } else if (digits.startsWith('212')) {
    digits = digits.substring(3);
  } else if (digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  return RegExp(r'^[5-7]\d{8}$').hasMatch(digits) ? '+212$digits' : null;
}

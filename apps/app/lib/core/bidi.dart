import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show Bidi;

/// Direction of a text from its first strong character (`dir="auto"` in the prototype): a French
/// sentence stays left-aligned in the right-to-left interface, an Arabic one right-aligned.
TextDirection autoDirection(String text, {TextDirection fallback = TextDirection.ltr}) {
  if (Bidi.hasAnyLtr(text) || Bidi.hasAnyRtl(text)) return Bidi.startsWithRtl(text) ? TextDirection.rtl : TextDirection.ltr;
  return fallback;
}

/// Isolates a value that must keep its left-to-right order inside right-to-left text (« 129 DH », « 86 % », « 4 / 5 »).
String isolateLtr(String value) => '\u2066$value\u2069';

extension BidiContext on BuildContext {
  /// [isolateLtr] in a right-to-left interface only, so left-to-right text carries no invisible marks.
  String ltr(String value) => Directionality.of(this) == TextDirection.rtl ? isolateLtr(value) : value;

  /// [ltr] for the first [part] of a longer [text] (`<span class="ltr">86 %</span> gratuites`): the sentence keeps its place,
  /// only the figure keeps its order. [text] comes back as it is when it has no such part.
  String ltrIn(String text, String part) {
    final at = Directionality.of(this) == TextDirection.rtl && part.isNotEmpty ? text.indexOf(part) : -1;
    return at < 0 ? text : '${text.substring(0, at)}${isolateLtr(part)}${text.substring(at + part.length)}';
  }
}

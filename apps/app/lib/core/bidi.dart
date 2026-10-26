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
  /// A whole text kept left to right in a right-to-left interface only, so left-to-right text carries no invisible marks.
  /// It is wrapped in left-to-right marks, not an isolate: a closing isolate mark at the end of a text makes Flutter lay
  /// it out on two lines when it sits in a baseline-aligned `Row` (the month of « Coûts » was 64 px high instead of 32).
  String ltr(String value) => Directionality.of(this) == TextDirection.rtl ? '\u200e$value\u200e' : value;

  /// [ltr] for the first [part] of a longer [text] (`<span class="ltr">86 %</span> gratuites`): the sentence keeps its place,
  /// only the figure keeps its order. [text] comes back as it is when it has no such part.
  String ltrIn(String text, String part) {
    if (Directionality.of(this) != TextDirection.rtl || part.isEmpty) return text;
    // The Arabic texts write the space before « % » as a plain one, the French ones as a no-break one.
    for (final candidate in {part, part.replaceAll('\u00a0', ' ')}) {
      final at = text.indexOf(candidate);
      if (at >= 0) return '${text.substring(0, at)}${isolateLtr(candidate)}${text.substring(at + candidate.length)}';
    }
    return text;
  }
}

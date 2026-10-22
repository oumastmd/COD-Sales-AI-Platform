import 'package:flutter/material.dart';

import '../../core/bidi.dart';

/// Text whose direction follows its content (`dir="auto"`), filling the width it is given.
/// Use it for words written by customers or by the AI, which can be French in an Arabic interface and the reverse.
class CodAutoText extends StatelessWidget {
  const CodAutoText(this.text, {super.key, this.style, this.maxLines, this.overflow, this.expand = true});

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  /// Fills the width it is given (default, so a French line stays left in an Arabic interface);
  /// `false` keeps the natural width, for bubbles that wrap their text.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: overflow ?? (maxLines == null ? null : TextOverflow.ellipsis),
      textDirection: autoDirection(text, fallback: Directionality.of(context)),
      textAlign: TextAlign.start,
    );
    return expand ? SizedBox(width: double.infinity, child: label) : label;
  }
}

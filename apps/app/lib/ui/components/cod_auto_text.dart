import 'package:flutter/material.dart';

import '../../core/bidi.dart';

/// Text whose direction follows its content (`dir="auto"`), filling the width it is given.
/// Use it for words written by customers or by the AI, which can be French in an Arabic interface and the reverse.
class CodAutoText extends StatelessWidget {
  const CodAutoText(this.text, {super.key, this.style, this.maxLines, this.overflow});

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: overflow ?? (maxLines == null ? null : TextOverflow.ellipsis),
      textDirection: autoDirection(text, fallback: Directionality.of(context)),
      textAlign: TextAlign.start,
    ),
  );
}

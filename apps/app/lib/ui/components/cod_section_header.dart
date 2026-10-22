import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';

/// Title of a group of content (`sech`): 18 px heading, optional action or caption at the end.
class CodSectionHeader extends StatelessWidget {
  const CodSectionHeader({super.key, required this.title, this.trailing, this.top = 24, this.bottom = 10});

  final String title;
  final Widget? trailing;
  final double top;
  final double bottom;

  /// Room the title keeps next to a long [trailing] text, which then wraps like the prototype's flex row does.
  static const _minTitle = 60.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: bottom),
    child: LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: CodText.heading.copyWith(color: context.cod.text, height: 24 / 18),
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: CodSpace.space3),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: math.max(0, constraints.maxWidth - CodSpace.space3 - _minTitle)),
              child: trailing!,
            ),
          ],
        ],
      ),
    ),
  );
}

/// Small uppercase label above a block (`over`).
class CodOverline extends StatelessWidget {
  const CodOverline(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: CodText.overline.copyWith(color: color ?? context.cod.textMuted, letterSpacing: 0.88, height: 14 / 11),
  );
}

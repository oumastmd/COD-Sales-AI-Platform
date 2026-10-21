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

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: bottom),
    child: Row(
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
        if (trailing != null) ...[const SizedBox(width: CodSpace.space3), trailing!],
      ],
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

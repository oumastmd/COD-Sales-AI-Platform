import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/cod_tokens.dart';
import 'svg_color.dart';

/// The mark of the sidebar header, as the prototype draws it inline: a filled speech bubble holding a ring and a gem.
/// (The design system's own symbol is an outline; the prototype wins.)
class CodAppMark extends StatelessWidget {
  const CodAppMark({super.key, this.size = 32, required this.semanticLabel});

  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">'
      '<path d="M7 3h18a5 5 0 0 1 5 5v12a5 5 0 0 1-5 5H14l-6 5v-5H7a5 5 0 0 1-5-5V8a5 5 0 0 1 5-5z" fill="${svgColor(c.brandPrimary)}"/>'
      '<path d="M10.5 15.5a5.5 5.5 0 1 0 11 0a5.5 5.5 0 1 0-11 0" fill="none" stroke="${svgColor(c.onBrandPrimary)}" stroke-width="2.2"/>'
      '<path d="M13.6 6.5h4.8l1.6 2.2-4 3.2-4-3.2z" fill="${svgColor(c.accent)}"/>'
      '</svg>',
      width: size,
      height: size,
      semanticsLabel: semanticLabel,
    );
  }
}

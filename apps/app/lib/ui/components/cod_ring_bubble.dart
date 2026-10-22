import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/cod_tokens.dart';

/// The ring-in-a-bubble drawing of the « all clear » states (inline in the prototype), coloured from the theme.
class CodRingBubble extends StatelessWidget {
  const CodRingBubble({super.key, this.width = 120});

  final double width;

  static String _hex(Color color) => '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 90" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M18 18a10 10 0 0 1 10-10h64a10 10 0 0 1 10 10v36a10 10 0 0 1-10 10H50l-16 14V64h-6a10 10 0 0 1-10-10z" stroke="${_hex(c.borderStrong)}" stroke-width="2"/>'
        '<path d="M48 39a12 12 0 1 0 24 0a12 12 0 1 0-24 0" stroke="${_hex(c.ai)}" stroke-width="2.5"/>'
        '<path d="M55 20h10l3 4-8 6-8-6z" stroke="${_hex(c.accent)}" stroke-width="2" fill="${_hex(c.accentSoft)}"/>'
        '</svg>';
    return ExcludeSemantics(
      child: SvgPicture.string(svg, width: width, height: width * 0.75),
    );
  }
}

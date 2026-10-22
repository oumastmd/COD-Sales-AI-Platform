import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/cod_tokens.dart';

enum CodLogoVariant { horizontal, vertical, symbol }

/// « COD Agent » logo, light or dark version following the theme.
class CodLogo extends StatelessWidget {
  const CodLogo({super.key, this.variant = CodLogoVariant.horizontal, required this.height, required this.semanticLabel});

  final CodLogoVariant variant;
  final double height;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final name = switch (variant) {
      CodLogoVariant.horizontal => 'horizontal',
      CodLogoVariant.vertical => 'vertical',
      CodLogoVariant.symbol => 'symbole',
    };
    final dark = context.brightness == Brightness.dark ? '-sombre' : '';
    return SvgPicture.asset('assets/logos/cod-agent-$name$dark.svg', height: height, semanticsLabel: semanticLabel);
  }
}

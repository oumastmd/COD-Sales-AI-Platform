import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';

enum CodIllustrations {
  escalationsEmpty('escalades-vides'),
  ordersEmpty('commandes-vides'),
  connectionError('erreur-connexion'),
  firstLaunch('premier-lancement'),
  searchEmpty('recherche-vide'),
  photoMissing('photo-manquante');

  const CodIllustrations(this.file);

  final String file;

  String get asset => 'assets/illustrations/$file.svg';
}

/// 160 × 120 illustration. The files are drawn in the light theme's colours; in the dark theme
/// each of them is mapped to its token so the drawing follows the theme.
class CodIllustration extends StatelessWidget {
  const CodIllustration(this.illustration, {super.key, this.width = 160});

  final CodIllustrations illustration;
  final double width;

  @override
  Widget build(BuildContext context) {
    final dark = context.brightness == Brightness.dark;
    return SvgPicture(
      SvgAssetLoader(illustration.asset, colorMapper: dark ? _ThemeColorMapper(context.cod) : null),
      width: width,
      height: width * 0.75,
      excludeFromSemantics: true,
    );
  }
}

class _ThemeColorMapper extends ColorMapper {
  const _ThemeColorMapper(this.c);

  final CodColors c;

  @override
  Color substitute(String? id, String elementName, String attributeName, Color color) => switch (color.toARGB32()) {
        0xFF1A2F56 => c.brandPrimary,
        0xFFE2ECFD => c.brandPrimarySoft,
        0xFFFFFFFF => c.surface,
        0xFFC6952C => c.accent,
        0xFFDCAC4D => c.accentInk,
        _ => color,
      };

  @override
  bool operator ==(Object other) => other is _ThemeColorMapper && other.c == c;

  @override
  int get hashCode => c.hashCode;
}

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/models/product.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';

/// Line drawings the prototype shows in place of the real photos (`ART`), one per category, on a 48 px grid.
const _art = {
  ProductCategory.ring: 'M14 29a10 10 0 1 0 20 0a10 10 0 1 0-20 0M19.5 11h9l3 4-7.5 6-7.5-6z',
  ProductCategory.necklace: 'M9 8c0 13 6.5 21 15 21s15-8 15-21M24 29v3M24 32l-4 4.5 4 5 4-5z',
  ProductCategory.bracelet: 'M7 24a17 8 0 1 0 34 0a17 8 0 1 0-34 0M7 24v3.5a17 8 0 0 0 34 0V24',
  ProductCategory.earrings:
      'M16 7v7M10.5 21a5.5 5.5 0 1 0 11 0a5.5 5.5 0 1 0-11 0M32 7v7M26.5 21a5.5 5.5 0 1 0 11 0a5.5 5.5 0 1 0-11 0M16 26.5v4M32 26.5v4',
  ProductCategory.jewelrySet: 'M8 7c0 11 6 18 13 18s13-7 13-18M21 25l-3.5 4 3.5 4.5 3.5-4.5zM36 27v4M33 36a3 3 0 1 0 6 0a3 3 0 1 0-6 0',
  ProductCategory.bangle: 'M8 24a16 9 0 1 0 32 0a16 9 0 1 0-32 0M12 19l3 4M18 16.5l3 4M25 15.8l3 4M32 17l3 4',
};

/// Colour of a finish (`--gold`, `--silver`, `--rose`).
Color metalColor(CodColors c, Metal metal) => switch (metal) {
  Metal.gold => c.metalGold,
  Metal.silver => c.metalSilver,
  Metal.rose => c.metalRoseGold,
};

/// Swatch of a finish (`metal`): 16 px disc with the finish colour and its thin outline.
class CodMetalDot extends StatelessWidget {
  const CodMetalDot(this.metal, {super.key, this.size = 16});

  final Metal metal;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: metalColor(c, metal), shape: BoxShape.circle, border: Border.all(color: c.metalOutline)),
      ),
    );
  }
}

/// The line drawing of a jewel category, in the colour of its finish.
class CodJewelArt extends StatelessWidget {
  const CodJewelArt({super.key, required this.category, required this.color, this.size = 36});

  final ProductCategory category;
  final Color color;
  final double size;

  static String _hex(Color color) => '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" fill="none" stroke="${_hex(color)}" stroke-width="2.4" '
      'stroke-linecap="round" stroke-linejoin="round"><path d="${_art[category]}"/></svg>',
      width: size,
      height: size,
    ),
  );
}

/// Photo frame (`ph`): rounded box holding a jewel drawing until the real photo is shown, with an optional corner tag.
class CodPhoto extends StatelessWidget {
  const CodPhoto({
    super.key,
    required this.category,
    required this.metal,
    this.width = 48,
    this.height = 48,
    this.artSize = 36,
    this.radius = 12,
    this.background,
    this.corner,
    this.semanticLabel,
  });

  final ProductCategory category;
  final Metal metal;
  final double width;
  final double height;
  final double artSize;
  final double radius;

  /// Frame colour; `surface-sunken` by default.
  final Color? background;

  /// Widget pinned to the bottom start corner (« Photo réelle »).
  final Widget? corner;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Semantics(
      label: semanticLabel,
      image: true,
      child: Container(
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: background ?? c.surfaceSunken, borderRadius: BorderRadius.circular(radius)),
        child: Stack(
          alignment: Alignment.center,
          children: [
            CodJewelArt(category: category, color: metalColor(c, metal), size: artSize),
            if (corner != null) PositionedDirectional(bottom: 8, start: 8, child: corner!),
          ],
        ),
      ),
    );
  }
}

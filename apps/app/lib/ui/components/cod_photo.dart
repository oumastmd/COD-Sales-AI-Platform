import 'package:flutter/material.dart';

import '../../theme/cod_tokens.dart';
import 'cod_icon.dart';

/// The stand-in shown until a real photo exists: a neutral product icon (the same for every category and every shop).
class CodProductArt extends StatelessWidget {
  const CodProductArt({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CodIcon(CodIcons.box, size: size, color: context.cod.textMuted));
}

/// Photo frame (`ph`): rounded box holding the product icon until the real photo is shown, with an optional corner tag.
class CodPhoto extends StatelessWidget {
  const CodPhoto({
    super.key,
    this.width = 48,
    this.height = 48,
    this.artSize = 36,
    this.radius = 12,
    this.background,
    this.corner,
    this.semanticLabel,
  });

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
            CodProductArt(size: artSize),
            if (corner != null) PositionedDirectional(bottom: 8, start: 8, child: corner!),
          ],
        ),
      ),
    );
  }
}

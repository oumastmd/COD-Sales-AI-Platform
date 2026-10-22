import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_pressable.dart';

/// Surface card (`card`): border, 16 px radius, level-1 shadow; level 2 on hover when tappable.
class CodCard extends StatelessWidget {
  const CodCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(CodSpace.space4),
    this.selected = false,
    this.borderColor,
    this.flat = false,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool selected;

  /// Border colour in place of `border` (the featured pack has an `accent` one).
  final Color? borderColor;

  /// No shadow (`box-shadow: none` on the tiles of « Coûts » and « Statistiques »).
  final bool flat;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(CodSpace.radiusLg);
    Widget box(bool hovered) {
      final c = context.cod;
      final b = context.brightness;
      return AnimatedContainer(
        duration: CodMotion.of(context, CodMotion.durationFast),
        padding: padding,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: radius,
          border: Border.all(color: selected ? c.brandSecondary : (borderColor ?? c.border)),
          boxShadow: [
            if (selected) BoxShadow(color: c.brandSecondary, spreadRadius: 1),
            if (!flat) ...hovered ? CodShadows.level2(b) : CodShadows.level1(b),
          ],
        ),
        child: child,
      );
    }

    if (onTap == null) return box(false);
    return CodPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: semanticLabel,
      borderRadius: radius,
      scaleOnPress: false,
      builder: (context, state) => box(state.hovered),
    );
  }
}

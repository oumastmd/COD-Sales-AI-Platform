import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_badge.dart';
import 'cod_icon.dart';
import 'cod_pressable.dart';
import 'cod_states.dart';

/// `outline` is the prototype's `btn-s` (the design system's default button); `secondary` is the soft fill.
enum CodButtonVariant { primary, secondary, outline, ghost, danger, dangerGhost }

/// The prototype keeps 44 px for `small` (smaller text and padding only); `large` is the full-width gesture button.
enum CodButtonSize { small, medium, large }

class CodButton extends StatelessWidget {
  const CodButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = CodButtonVariant.primary,
    this.size = CodButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.mirrorIcon = false,
    this.block = false,
    this.loading = false,
    this.horizontalPadding,
    this.showLabel = true,
    this.minHeight,
    this.iconSize,
  }) : assert(showLabel || icon != null, 'A button without its label needs an icon');

  final String label;
  final VoidCallback? onPressed;
  final CodButtonVariant variant;
  final CodButtonSize size;
  final CodIcons? icon;

  /// Icon after the label (« Passer à … › »); directional icons flip in right-to-left.
  final CodIcons? trailingIcon;

  /// Mirrors the leading icon in right-to-left layouts (the send plane of a question's answer).
  final bool mirrorIcon;
  final bool block;
  final bool loading;

  /// Side padding replacing the size's own: 0 for a text link that lines up with the content next to it,
  /// less for a long label in a narrow cell.
  final double? horizontalPadding;

  /// `false` shows the icon alone (the trash of an answer): [label] is then only what a screen reader says.
  /// The button is as wide as its icon and padding, 40 px for a small one, like the prototype's.
  final bool showLabel;

  /// Least height in place of the size's own (the main button of a footer is 52 px).
  final double? minHeight;

  /// Size of the icon in place of the size's own (20 px in the main button of a footer).
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final large = size == CodButtonSize.large;
    final radius = BorderRadius.circular(large ? CodProto.buttonLgRadius : CodSpace.radiusMd);
    final textStyle = switch (size) {
      CodButtonSize.small => CodText.label.copyWith(fontSize: 13),
      CodButtonSize.medium => CodText.label,
      CodButtonSize.large => CodText.label.copyWith(fontSize: 16, height: 1.375),
    };
    final sidePadding = switch (size) {
      CodButtonSize.small => CodSpace.space3,
      CodButtonSize.medium => CodSpace.space4,
      CodButtonSize.large => CodSpace.space6,
    };
    final padding = horizontalPadding ?? sidePadding;
    final enabled = onPressed != null && !loading;

    return CodPressable(
      onTap: enabled ? onPressed : null,
      borderRadius: radius,
      semanticLabel: showLabel ? null : label,
      builder: (context, state) {
        final colors = _colors(c, state);
        final content = Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              CodIcon(icon!, size: iconSize ?? (large ? CodSize.iconMd : CodSize.iconSm), color: colors.fg, mirror: mirrorIcon),
              if (showLabel) const SizedBox(width: CodSpace.space2),
            ],
            if (showLabel)
              Flexible(
                child: Text(label, style: textStyle.copyWith(color: colors.fg), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            if (trailingIcon != null) ...[
              const SizedBox(width: CodSpace.space2),
              CodIcon(trailingIcon!, size: large ? CodSize.iconMd : CodSize.iconSm, color: colors.fg),
            ],
          ],
        );
        return Opacity(
          opacity: onPressed == null ? CodOpacity.disabled : 1,
          child: AnimatedContainer(
            duration: CodMotion.of(context, CodMotion.durationFast),
            constraints: BoxConstraints(minHeight: minHeight ?? (large ? CodProto.buttonLgH : CodSize.controlH), minWidth: showLabel ? CodSize.touchTarget : 0),
            width: block || large ? double.infinity : null,
            padding: EdgeInsets.symmetric(horizontal: padding),
            decoration: BoxDecoration(
              color: colors.bg,
              borderRadius: radius,
              border: colors.border == null ? null : Border.all(color: colors.border!),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Visibility.maintain(visible: !loading, child: content),
                if (loading) CodSpinner(color: colors.fg),
              ],
            ),
          ),
        );
      },
    );
  }

  ({Color bg, Color fg, Color? border}) _colors(CodColors c, CodPressState s) {
    final overlay = s.pressed ? c.surfacePressed : (s.hovered ? c.surfaceHover : null);
    Color over(Color base) => overlay == null ? base : Color.alphaBlend(overlay, base);
    return switch (variant) {
      CodButtonVariant.primary => (
          bg: s.pressed ? c.brandPrimaryPressed : (s.hovered ? c.brandPrimaryHover : c.brandPrimary),
          fg: c.onBrandPrimary,
          border: null,
        ),
      CodButtonVariant.secondary => (bg: over(c.brandPrimarySoft), fg: c.brandSecondary, border: null),
      CodButtonVariant.outline => (
          bg: s.hovered || s.pressed ? c.surfaceSunken : c.surface,
          fg: c.text,
          border: c.borderStrong,
        ),
      CodButtonVariant.ghost => (bg: overlay ?? Colors.transparent, fg: c.link, border: null),
      CodButtonVariant.danger => (bg: over(c.danger), fg: c.onDanger, border: null),
      CodButtonVariant.dangerGhost => (bg: overlay ?? Colors.transparent, fg: c.danger, border: null),
    };
  }
}

/// Round 44 px icon button (`ibtn`), always with an accessible label; optional red badge.
class CodIconButton extends StatelessWidget {
  const CodIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.badge = 0,
    this.color,
    this.mirror = false,
    this.dimWhenDisabled = true,
  });

  final CodIcons icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final int badge;
  final Color? color;

  /// A disabled button of the prototype keeps its look (`disabled` without a style): the arrows of « Questions de l'IA ».
  final bool dimWhenDisabled;

  /// Flips the icon in right-to-left layouts (`class="dir"`), for a glyph that points the way (« Étape suivante »).
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final radius = BorderRadius.circular(CodSpace.radiusFull);
    return CodPressable(
      onTap: onPressed,
      borderRadius: radius,
      semanticLabel: semanticLabel,
      builder: (context, state) => Opacity(
        opacity: onPressed == null && dimWhenDisabled ? CodOpacity.disabled : 1,
        child: AnimatedContainer(
          duration: CodMotion.of(context, CodMotion.durationFast),
          width: CodSize.touchTarget,
          height: CodSize.touchTarget,
          decoration: BoxDecoration(
            color: state.hovered || state.pressed ? c.surfaceHover : Colors.transparent,
            borderRadius: radius,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              CodIcon(icon, color: color ?? c.text, mirror: mirror),
              if (badge > 0)
                PositionedDirectional(top: 3, end: 1, child: CodBadge(count: badge, small: true)),
            ],
          ),
        ),
      ),
    );
  }
}

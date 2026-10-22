import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_highlight.dart';
import 'cod_icon.dart';
import 'cod_pressable.dart';

/// Filter or choice chip (`chip`): 36 px visual, 44 px touch area, solid brand fill when selected.
class CodChip extends StatelessWidget {
  const CodChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.count,
    this.icon,
    this.leading,
    this.onRemove,
    this.removeLabel,
    this.danger = false,
    this.highlighted = false,
  }) : assert(onRemove == null || removeLabel != null, 'A removable chip needs an accessible label for its remove button');

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final int? count;
  final CodIcons? icon;

  /// Any widget before the label: a status dot, a finish swatch.
  final Widget? leading;
  final VoidCallback? onRemove;
  final String? removeLabel;

  /// Red outline and text, for what the AI must never say (the banned phrases).
  final bool danger;

  /// Draws the eye to the chip for a moment (`hl`): a banned phrase opened from a blocked reply.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final fg = selected ? c.onBrandPrimary : (danger ? c.danger : c.text);
    final radius = BorderRadius.circular(CodSpace.radiusFull);
    final style = CodText.bodySm.copyWith(fontWeight: FontWeight.w600, color: fg);
    return CodPressable(
      onTap: onTap,
      selected: selected,
      borderRadius: radius,
      scaleOnPress: false,
      builder: (context, state) => Padding(
        padding: const EdgeInsets.symmetric(vertical: (CodSize.touchTarget - CodProto.chipH) / 2),
        child: Opacity(
          // A chip that only holds a remove button (the alternative names) is not disabled.
          opacity: onTap == null && onRemove == null ? CodOpacity.disabled : 1,
          child: CodHighlight(
            active: highlighted,
            radius: CodSpace.radiusFull,
            child: Container(
              height: CodProto.chipH,
              // With a remove button the prototype's `margin-inline-end: -6px` leaves 6 px after it.
              padding: EdgeInsetsDirectional.only(start: CodSpace.space3, end: onRemove == null ? CodSpace.space3 : 6),
              decoration: BoxDecoration(
                color: selected ? c.brandPrimary : c.surface,
                border: Border.all(color: selected ? c.brandPrimary : (danger ? c.danger : c.border)),
                borderRadius: radius,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[CodIcon(icon!, size: CodSize.iconSm, color: fg), const SizedBox(width: 6)],
                  if (leading != null) ...[leading!, const SizedBox(width: 6)],
                  Text(label, style: style),
                  if (count != null) ...[
                    const SizedBox(width: 6),
                    Opacity(
                      opacity: 0.75,
                      child: Text('$count', style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                    ),
                  ],
                  if (onRemove != null) ...[
                    const SizedBox(width: 6),
                    _RemoveButton(onTap: onRemove!, label: removeLabel!, color: fg),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The scrolling strip of filter chips under a title (`chips`): 16 px margins on mobile, 32 on desktop, 8 px between chips.
/// The prototype pads it 6 px above and 10 below around 36 px chips; ours are 44 px high (4 px of touch area on each side).
class CodChipStrip extends StatelessWidget {
  const CodChipStrip({super.key, required this.chips, this.top = 2});

  final List<Widget> chips;

  /// Space above the chips: the prototype gives the suggestions of the sandbox 2 px more.
  final double top;

  @override
  Widget build(BuildContext context) {
    final margin = context.isDesktop ? CodSpace.space8 : CodSpace.space4;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(margin, top, margin, 6),
      child: Row(spacing: CodSpace.space2, children: chips),
    );
  }
}

/// Chips wrapped on several rows (`row g6 wrapr`), 6 px apart. A chip is laid out 44 px high (36 visual, 4 px of touch area
/// above and below), so rows sit 2 px closer than their gap; callers take the 4 px at each end of the group into account.
class CodChipWrap extends StatelessWidget {
  const CodChipWrap({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 6, runSpacing: -2, children: children);
}

/// A label over a group of choice chips (`field` + `row g6 wrapr`). The group takes 4 px less than its chips' touch areas
/// would give it, so what follows it keeps the prototype's distance: leave 8 px after it instead of 12.
class CodChoiceField extends StatelessWidget {
  const CodChoiceField({super.key, required this.label, required this.chips});

  /// Space to leave after the group in place of the usual 12 px.
  static const gapAfter = 8.0;

  final String label;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: CodText.label.copyWith(color: context.cod.text)),
      // 6 px under the label, of which the first row's 4 px of touch area.
      const SizedBox(height: 2),
      CodChipWrap(children: chips),
    ],
  );
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.onTap, required this.label, required this.color});

  final VoidCallback onTap;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(CodSpace.radiusFull);
    return CodPressable(
      onTap: onTap,
      semanticLabel: label,
      borderRadius: radius,
      builder: (context, state) => Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(color: state.hovered ? context.cod.surfaceHover : null, borderRadius: radius),
        // Only the background changes on hover: the cross keeps the colour of the chip.
        child: Center(child: CodIcon(CodIcons.close, size: CodSize.iconSm, color: color)),
      ),
    );
  }
}

enum CodTagTone { neutral, ai, whatsapp, warning, danger, success, info, accent, primary }

/// Non-interactive label (`tag`): « Message gratuit », « IA », « Rupture »…
class CodTag extends StatelessWidget {
  const CodTag({super.key, required this.label, this.tone = CodTagTone.neutral, this.icon, this.minWidth});

  final String label;
  final CodTagTone tone;
  final CodIcons? icon;

  /// Least width, the label then centred (the delay of a city).
  final double? minWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final (bg, fg) = switch (tone) {
      CodTagTone.neutral => (c.surfaceSunken, c.textMuted),
      CodTagTone.ai => (c.aiSoft, c.ai),
      CodTagTone.whatsapp => (c.whatsappSoft, c.whatsappInk),
      CodTagTone.warning => (c.warningSoft, c.warning),
      CodTagTone.danger => (c.dangerSoft, c.danger),
      CodTagTone.success => (c.successSoft, c.success),
      CodTagTone.info => (c.infoSoft, c.info),
      CodTagTone.accent => (c.accentSoft, c.accentInk),
      CodTagTone.primary => (c.brandPrimarySoft, c.brandPrimary),
    };
    return Container(
      constraints: BoxConstraints(minHeight: CodProto.tagH, minWidth: minWidth ?? 0),
      alignment: minWidth == null ? null : Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(CodSpace.radiusSm)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[CodIcon(icon!, size: 12, color: fg), const SizedBox(width: CodSpace.space1)],
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.labelSm.copyWith(letterSpacing: 0, color: fg)),
          ),
        ],
      ),
    );
  }
}

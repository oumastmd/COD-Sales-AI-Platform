import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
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

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final fg = selected ? c.onBrandPrimary : c.text;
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
          opacity: onTap == null ? CodOpacity.disabled : 1,
          child: Container(
            height: CodProto.chipH,
            padding: EdgeInsetsDirectional.only(start: CodSpace.space3, end: onRemove == null ? CodSpace.space3 : CodSpace.space1),
            decoration: BoxDecoration(
              color: selected ? c.brandPrimary : c.surface,
              border: Border.all(color: selected ? c.brandPrimary : c.border),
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
                  const SizedBox(width: CodSpace.space1),
                  _RemoveButton(onTap: onRemove!, label: removeLabel!, color: c.textMuted),
                ],
              ],
            ),
          ),
        ),
      ),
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
        child: Center(child: CodIcon(CodIcons.close, size: CodSize.iconSm, color: state.hovered ? context.cod.text : color)),
      ),
    );
  }
}

enum CodTagTone { neutral, ai, whatsapp, warning, danger, success, info, accent, primary }

/// Non-interactive label (`tag`): « Message gratuit », « IA », « Rupture »…
class CodTag extends StatelessWidget {
  const CodTag({super.key, required this.label, this.tone = CodTagTone.neutral, this.icon});

  final String label;
  final CodTagTone tone;
  final CodIcons? icon;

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
      constraints: const BoxConstraints(minHeight: CodProto.tagH),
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

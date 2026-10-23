import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';

/// `onSunken` is the count on a sunken column (`badge nb` with a `surface` fill).
enum CodBadgeVariant { danger, neutral, warning, brand, onSunken }

/// Counter for what waits for the seller; the parent provides the accessible label.
class CodBadge extends StatelessWidget {
  const CodBadge({super.key, required this.count, this.variant = CodBadgeVariant.danger, this.small = false, this.tiny = false});

  final int count;
  final CodBadgeVariant variant;

  /// 18 px version used on icon buttons and the bottom bar.
  final bool small;

  /// 16 px version of the collapsed sidebar (`.rail .side .nav .badge`).
  final bool tiny;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final (bg, fg) = switch (variant) {
      CodBadgeVariant.danger => (c.danger, c.onDanger),
      CodBadgeVariant.neutral => (c.surfaceSunken, c.text),
      CodBadgeVariant.warning => (c.warningSoft, c.warning),
      CodBadgeVariant.brand => (c.brandPrimary, c.onBrandPrimary),
      CodBadgeVariant.onSunken => (c.surface, c.text),
    };
    final h = tiny ? CodProto.badgeTinyH : (small ? CodProto.badgeSmallH : 20.0);
    return Container(
      constraints: BoxConstraints(minWidth: h),
      height: h,
      padding: EdgeInsets.symmetric(horizontal: tiny ? 4 : (small ? 5 : 6)),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(CodSpace.radiusFull)),
      child: Center(
        widthFactor: 1,
        child: Text(
          count > 99 ? '99+' : '$count',
          style: CodText.labelSm.copyWith(fontSize: tiny ? 10 : (small ? 11 : 12), height: 1, letterSpacing: 0, color: fg, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );
  }
}

/// Unread marker without a count.
class CodDot extends StatelessWidget {
  const CodDot({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color ?? context.cod.danger, shape: BoxShape.circle),
      );
}

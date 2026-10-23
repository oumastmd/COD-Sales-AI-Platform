import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_icon.dart';

/// Status or reason pill (`pill`): 24 px high, 6 px radius, any foreground/background pair
/// (order statuses, reasons of a question, kinds of request).
class CodPill extends StatelessWidget {
  const CodPill({super.key, required this.label, required this.fg, required this.bg, this.icon, this.height = CodProto.pillH, this.iconSize = CodSize.iconSm, this.fontSize});

  final String label;
  final Color fg;
  final Color bg;
  final CodIcons? icon;
  final double height;
  final double iconSize;

  /// Smaller text for the cards of the orders board (11 px).
  final double? fontSize;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.symmetric(horizontal: CodSpace.space2),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(CodSpace.radiusSm)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[CodIcon(icon!, size: iconSize, color: fg), const SizedBox(width: CodSpace.space1)],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.labelSm.copyWith(letterSpacing: 0, color: fg, fontSize: fontSize)),
        ),
      ],
    ),
  );
}

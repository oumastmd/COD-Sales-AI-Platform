import 'package:flutter/material.dart';

import '../../theme/cod_tokens.dart';
import 'cod_icon.dart';

/// Round badge holding an icon in any foreground/background pair (activity lines, tiles, timelines).
class CodIconAvatar extends StatelessWidget {
  const CodIconAvatar({super.key, required this.icon, required this.fg, required this.bg, this.size = 32, this.iconSize = CodSize.iconSm});

  final CodIcons icon;
  final Color fg;
  final Color bg;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Center(
        child: CodIcon(icon, size: iconSize, color: fg),
      ),
    ),
  );
}

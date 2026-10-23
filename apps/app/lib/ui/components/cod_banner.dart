import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_icon.dart';

/// `quiet`: quiet hours (reassures, never an alert colour); `paused`: AI paused; `warning`: offline.
enum CodBannerTone { quiet, paused, warning }

/// Full-width state banner at the top of the screen (`banner`), always icon + text.
class CodBanner extends StatelessWidget {
  const CodBanner({super.key, required this.text, required this.tone, required this.icon, this.action, this.radius = 0, this.iconSize = CodSize.iconMd});

  final String text;
  final CodBannerTone tone;
  final CodIcons icon;
  final Widget? action;

  /// Rounded corners for a banner that sits inside the page rather than across it (the sandbox's).
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final (bg, fg) = switch (tone) {
      CodBannerTone.quiet => (c.brandPrimarySoft, c.text),
      CodBannerTone.paused => (c.dangerSoft, c.danger),
      CodBannerTone.warning => (c.warningSoft, c.warning),
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: CodSize.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: CodSpace.space2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(radius)),
        child: Row(
          children: [
            CodIcon(icon, size: iconSize, color: fg),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: CodText.bodySm.copyWith(fontWeight: FontWeight.w500, color: fg))),
            if (action != null) ...[const SizedBox(width: 10), action!],
          ],
        ),
      ),
    );
  }
}

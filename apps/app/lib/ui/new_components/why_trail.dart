import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../components/cod_icon.dart';
import '../components/cod_pressable.dart';

final _blocked = RegExp('bloqu|introuvable|Aucun', caseSensitive: false);

/// « Pourquoi cette réponse ? » (`WhyTrail`): what the AI relied on and what the pre-send check found.
class WhyTrail extends StatelessWidget {
  const WhyTrail({super.key, required this.reasons, required this.open, required this.onToggle});

  final List<String> reasons;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CodPressable(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(CodSpace.radiusSm),
          semanticLabel: l.whyButton,
          scaleOnPress: false,
          builder: (context, state) => ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: CodSpace.space1),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CodIcon(CodIcons.shield, size: CodSize.iconSm, color: c.ai),
                    const SizedBox(width: CodSpace.space1),
                    Flexible(
                      child: Text(
                        l.whyButton,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CodText.labelSm.copyWith(letterSpacing: 0, color: c.ai),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (open)
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: CodSpace.space2),
            constraints: const BoxConstraints(maxWidth: 280),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.border),
              borderRadius: BorderRadius.circular(CodSpace.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, reason) in reasons.indexed) ...[
                  if (i > 0) const SizedBox(height: CodSpace.space1),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: CodIcon(_blocked.hasMatch(reason) ? CodIcons.alert : CodIcons.check, size: 12, color: c.ai),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          reason,
                          style: CodText.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w400),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

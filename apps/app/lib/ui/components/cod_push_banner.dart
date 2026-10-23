import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_icon.dart';
import 'cod_icon_avatar.dart';
import 'cod_pressable.dart';

/// What a notification is about: sets its icon, its colours and the word that invites to act.
enum CodPushKind { question, order, message }

/// A push notification as the phone shows it (`push`): the app's name and « maintenant », a title, a line of detail and
/// what tapping does. Rises 24 px and fades in.
class CodPushBanner extends StatelessWidget {
  const CodPushBanner({super.key, required this.kind, required this.title, required this.body, required this.onTap});

  final CodPushKind kind;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final (icon, fg, bg, cta) = switch (kind) {
      CodPushKind.question => (CodIcons.bell, c.warning, c.warningSoft, l.pushCtaAnswer),
      CodPushKind.order => (CodIcons.clock, c.statusToValidate, c.statusToValidateSoft, l.pushCtaValidate),
      CodPushKind.message => (CodIcons.conversation, c.ai, c.aiSoft, l.pushCtaOpen),
    };
    final radius = BorderRadius.circular(18);
    final banner = CodPressable(
      onTap: onTap,
      borderRadius: radius,
      semanticLabel: '$title. $body',
      scaleOnPress: false,
      builder: (context, state) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: CodSpace.space3),
        decoration: BoxDecoration(
          color: c.surfaceRaised,
          border: Border.all(color: c.border),
          borderRadius: radius,
          boxShadow: CodShadows.level3(context.brightness),
        ),
        child: ExcludeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CodSpace.space3,
            children: [
              CodIconAvatar(icon: icon, fg: fg, bg: bg, size: CodSize.avatarMd, iconSize: CodSize.iconMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(l.pushBrand, style: CodText.caption.copyWith(color: c.textMuted)),
                        Text(l.pushNow, style: CodText.caption.copyWith(color: c.textMuted)),
                      ],
                    ),
                    Text(title, style: CodText.label.copyWith(color: c.text)),
                    Text(body, style: CodText.bodySm.copyWith(color: c.text)),
                    const SizedBox(height: CodSpace.space1),
                    Text(cta, style: CodText.caption.copyWith(color: c.link, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return banner;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: const Cubic(0.34, 1.4, 0.64, 1),
      child: banner,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, -24 * (1 - t)),
          child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
        ),
      ),
    );
  }
}

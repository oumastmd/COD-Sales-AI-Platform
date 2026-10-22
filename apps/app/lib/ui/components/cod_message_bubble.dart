import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_avatar.dart';

/// Who a message comes from, which sets its side and colour.
enum CodMessageSide { incoming, ai, seller }

/// Chat message (`msg`): sender line, bubble, delivery line, and anything that hangs under it (« Pourquoi cette réponse ? »).
/// Incoming messages sit at the start and outgoing ones at the end; the bubble's tail corner follows the side.
class CodMessageBubble extends StatelessWidget {
  const CodMessageBubble({super.key, required this.side, required this.child, this.who, this.meta, this.below, this.compact = false, this.maxWidthFactor});

  final CodMessageSide side;
  final Widget child;

  /// Sender label above the bubble (« IA », « Vous »); none for the customer.
  final String? who;
  final Widget? meta;
  final Widget? below;

  /// Small version for a conversation preview: 14 px text, up to 88 % of the width, no entrance animation.
  final bool compact;

  /// Share of the available width the bubble may take, in place of the usual 84 % (62 % on desktop).
  final double? maxWidthFactor;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final incoming = side == CodMessageSide.incoming;
    final fill = switch (side) {
      CodMessageSide.incoming => c.surface,
      CodMessageSide.ai => c.aiSoft,
      CodMessageSide.seller => c.brandPrimarySoft,
    };
    const round = Radius.circular(16);
    const tail = Radius.circular(4);
    final radius = incoming
        ? const BorderRadiusDirectional.only(topStart: round, topEnd: round, bottomEnd: round, bottomStart: tail)
        : const BorderRadiusDirectional.only(topStart: round, topEnd: round, bottomStart: round, bottomEnd: tail);
    // Up to 84 % of the thread's width on mobile, 62 % on desktop (`max-width` of `.msg`).
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: incoming ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth * (maxWidthFactor ?? (compact ? 0.88 : (context.isDesktop ? 0.62 : 0.84)))),
          child: CodMessageEnter(
            enabled: !compact,
            child: Column(
              crossAxisAlignment: incoming ? CrossAxisAlignment.start : CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (who != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: CodSpace.space1),
                    // The line of the sender is 22 px high (`line-height` of `.who`), though its avatar is 18.
                    child: SizedBox(
                      height: 22,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (side == CodMessageSide.ai) ...[const CodAvatar.ai(size: CodAvatarSize.tiny), const SizedBox(width: 6)],
                          Flexible(
                            child: Text(
                              who!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: CodText.labelSm.copyWith(letterSpacing: 0, color: c.textMuted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: radius,
                    border: incoming ? Border.all(color: c.border) : null,
                  ),
                  child: DefaultTextStyle.merge(
                    style: (compact ? CodText.body.copyWith(fontSize: 14, height: 20 / 14) : CodText.bodyLg).copyWith(color: c.text),
                    child: child,
                  ),
                ),
                if (meta != null)
                  Padding(
                    padding: const EdgeInsets.only(top: CodSpace.space1),
                    child: meta,
                  ),
                ?below,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A new message, or a new line of the AI's log, rises 10 px and fades in (`msgIn`, 320 ms); nothing moves when animations are reduced.
class CodMessageEnter extends StatelessWidget {
  const CodMessageEnter({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled || MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: CodMotion.durationSlow,
      curve: CodMotion.easeEnter,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: Transform.scale(scale: 0.98 + 0.02 * t, child: child),
        ),
      ),
    );
  }
}

/// Centred system line between messages (`ev`): « Arrivée par la pub… », « Vous avez pris la main… ».
class CodSystemEvent extends StatelessWidget {
  const CodSystemEvent({super.key, required this.text, required this.icon, this.color});

  final String text;
  final Widget icon;

  /// Colour of the text in place of the muted one (a blocked reply is red).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Align(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 0.94 * MediaQuery.sizeOf(context).width),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: 5),
          decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(CodSpace.radiusFull)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: CodText.caption.copyWith(color: color ?? c.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

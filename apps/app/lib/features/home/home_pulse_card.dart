import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../app/shell/ai_pause.dart';
import '../../core/formats.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_avatar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_auto_text.dart';
import '../../ui/components/cod_pulse.dart';
import '../conversations/conversation_filter.dart';
import 'home_state.dart';

/// « L’IA répond en ce moment » (`AiPulse`): what the AI is doing, and the pause switch.
class HomePulseCard extends ConsumerWidget {
  const HomePulseCard({super.key, required this.home});

  final HomeState home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final paused = home.settings.paused;
    final quiet = ref.watch(quietHoursActiveProvider);
    final (title, subtitle) = paused
        ? (l.homePulsePausedTitle, l.homePulsePausedSub)
        : quiet
        ? (l.homePulseQuietTitle, l.homePulseQuietSub('${pad2(home.settings.quietEndHour)}:00'))
        : (l.homePulseTitle, l.homePulseSub(home.aiConversations, home.stats.lastReplySeconds));
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: c.aiSoft,
        // `border-color: transparent` in the prototype: the 1 px still takes room.
        border: Border.all(color: Colors.transparent),
        borderRadius: BorderRadius.circular(CodSpace.radiusLg),
      ),
      child: Row(
        children: [
          Expanded(
            child: CodPressable(
              onTap: () {
                ref.read(conversationFilterProvider.notifier).set(ConversationFilter.ai);
                context.openScreen(AppScreen.conversations);
              },
              borderRadius: BorderRadius.circular(CodSpace.radiusMd),
              semanticLabel: '$title. $subtitle',
              scaleOnPress: false,
              builder: (context, state) => ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: CodSize.touchTarget),
                  child: Row(
                    children: [
                      const CodAvatar.ai(),
                      const SizedBox(width: CodSpace.space3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CodPulse(paused: paused),
                                const SizedBox(width: CodSpace.space2),
                                Flexible(
                                  child: Text(title, style: CodText.label.copyWith(color: c.text)),
                                ),
                              ],
                            ),
                            CodAutoText(subtitle, style: CodText.bodySm.copyWith(color: c.textMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: CodSpace.space3),
          CodButton(
            label: paused ? l.bannerResume : l.homePause,
            icon: paused ? CodIcons.play : CodIcons.pause,
            size: CodButtonSize.small,
            variant: CodButtonVariant.outline,
            onPressed: () => toggleAiPause(context, ref),
          ),
        ],
      ),
    );
  }
}

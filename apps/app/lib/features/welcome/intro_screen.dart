import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/intro_seen.dart';
import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/display_text.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_mark.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_message_bubble.dart';
import '../../ui/components/cod_page_dots.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_segmented.dart';
import 'auth_page.dart';
import 'welcome_state.dart';

const _slideCount = 3;

/// « Bienvenue »: three slides saying what the agent does, then the sign-in. « Passer » goes straight to it.
class IntroScreen extends ConsumerWidget {
  const IntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final desktop = context.isDesktop;
    final page = ref.watch(introPageProvider).clamp(0, _slideCount - 1);
    final kicker = [l.introKicker1, l.introKicker2, l.introKicker3][page];
    final title = [l.introTitle1, l.introTitle2, l.introTitle3][page];
    final body = [l.introBody1, l.introBody2, l.introBody3][page];
    final last = page == _slideCount - 1;

    void toLogin() {
      ref.read(introSeenProvider.notifier).markSeen();
      context.openTab(AppScreen.login);
    }

    void next() => last ? toLogin() : ref.read(introPageProvider.notifier).set(page + 1);

    return AuthPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: CodSpace.space4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  spacing: CodSpace.space2,
                  children: [
                    CodAppMark(semanticLabel: l.appTitle),
                    Text(l.appTitle, style: CodText.subheading.copyWith(color: c.text)),
                  ],
                ),
                CodButton(label: l.introSkip, variant: CodButtonVariant.ghost, onPressed: toLogin),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: CodSpace.space6, vertical: CodSpace.space2),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight - 2 * CodSpace.space2),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 28,
                      children: [
                        Align(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 340),
                            child: switch (page) {
                              0 => const _WhatsappSlide(),
                              1 => const _QuestionSlide(),
                              _ => const _OrderSlide(),
                            },
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: CodSpace.space3,
                          children: [
                            CodOverline(kicker),
                            Semantics(
                              header: true,
                              child: Text(title, style: context.display(desktop ? CodText.displayLg : CodText.displaySm).copyWith(color: c.text)),
                            ),
                            Text(body, style: CodText.bodyLg.copyWith(color: c.textMuted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(CodSpace.space6, 0, CodSpace.space6, CodSpace.space8),
            child: Column(
              spacing: CodSpace.space4,
              children: [
                CodPageDots(count: _slideCount, current: page, mainAxisAlignment: MainAxisAlignment.center),
                CodButton(label: last ? l.introStart : l.introContinue, size: CodButtonSize.large, block: true, onPressed: next),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A customer asks a price, the AI answers by itself.
class _WhatsappSlide extends StatelessWidget {
  const _WhatsappSlide();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return ExcludeSemantics(
      child: CodCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CodSpace.space2,
          children: [
            Row(
              spacing: CodSpace.space2,
              children: [
                CodTag(label: l.introWhatsapp, tone: CodTagTone.whatsapp, icon: CodIcons.whatsapp),
                Text('21:12', style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
            CodMessageBubble(side: CodMessageSide.incoming, maxWidthFactor: 0.9, child: Text(l.introCustomerMessage)),
            CodMessageBubble(side: CodMessageSide.ai, maxWidthFactor: 0.9, who: l.introAiWho, child: Text(l.introAiReply)),
          ],
        ),
      ),
    );
  }
}

/// The AI asks the seller and the seller picks what to remember.
class _QuestionSlide extends StatelessWidget {
  const _QuestionSlide();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return ExcludeSemantics(
      child: CodCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CodSpace.space3,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CodTag(label: l.introQuestionTag, tone: CodTagTone.warning, icon: CodIcons.bell),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: CodSpace.space3),
              decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(CodSpace.radiusMd + 2)),
              child: Text(l.introQuote, style: CodText.body.copyWith(color: c.text)),
            ),
            // Only a picture of the choice: not reachable by touch or keyboard.
            IgnorePointer(
              child: CodSegmented<int>(
                segments: [CodSegment(value: 0, label: l.introRememberAll), CodSegment(value: 1, label: l.questionParticular)],
                selected: 0,
                onChanged: (_) {},
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The customer confirmed: the seller validates in one tap.
class _OrderSlide extends StatelessWidget {
  const _OrderSlide();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return ExcludeSemantics(
      child: CodCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CodSpace.space3,
          children: [
            Row(
              spacing: CodSpace.space2,
              children: [
                Expanded(
                  child: Text(l.introOrderWho, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.subheading.copyWith(color: c.text)),
                ),
                Text(l.introOrderTotal, style: CodText.price.copyWith(color: c.text)),
              ],
            ),
            Text(l.introOrderDetail, style: CodText.bodySm.copyWith(color: c.textMuted)),
            // The button of the picture: it validates nothing.
            IgnorePointer(
              child: CodButton(label: l.validationCta, icon: CodIcons.check, block: true, onPressed: () {}),
            ),
          ],
        ),
      ),
    );
  }
}

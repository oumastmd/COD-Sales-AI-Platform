import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bidi.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_choices.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_auto_text.dart';
import '../../ui/components/cod_banner.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_message_bubble.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_segmented.dart';
import '../../ui/components/cod_states.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_typing_dots.dart';
import 'sandbox_engine.dart';
import 'sandbox_state.dart';

/// « Bac à sable »: the seller writes as a customer and watches the AI answer, and the journal of every tool it used and
/// every check it passed. Nothing leaves the app. On a wide window the two sit side by side, on a phone behind two tabs.
class SandboxScreen extends ConsumerStatefulWidget {
  const SandboxScreen({super.key});

  @override
  ConsumerState<SandboxScreen> createState() => _SandboxScreenState();
}

class _SandboxScreenState extends ConsumerState<SandboxScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _tap(String id, String title) => ref.read(sandboxProvider.notifier).send(title, replyId: id);

  void _send(String text) {
    ref.read(sandboxProvider.notifier).send(text);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(sandboxProvider);
    final controller = ref.read(sandboxProvider.notifier);
    final desktop = context.isDesktop;

    final chat = _ChatPane(state: state, input: _input, onSend: _send, onTap: _tap);
    final log = _LogPane(entries: state.log);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navSandbox,
          actions: [
            CodButton(label: l.sandboxReset, icon: CodIcons.reset, variant: CodButtonVariant.ghost, size: CodButtonSize.small, onPressed: controller.reset),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4),
          child: CodBanner(text: l.sandboxBanner, tone: CodBannerTone.quiet, icon: CodIcons.flask, radius: CodSpace.radiusMd, iconSize: CodSize.iconSm),
        ),
        if (!desktop)
          Padding(
            padding: const EdgeInsets.fromLTRB(CodSpace.space4, 10, CodSpace.space4, 0),
            child: CodSegmented<SandboxPane>(
              segments: [
                CodSegment(value: SandboxPane.chat, label: l.sandboxTabChat),
                CodSegment(value: SandboxPane.log, label: l.sandboxTabLog(state.log.length)),
              ],
              selected: state.pane,
              onChanged: controller.showPane,
            ),
          ),
        Expanded(
          child: desktop
              ? LayoutBuilder(
                  builder: (context, constraints) => Row(
                    children: [
                      Expanded(child: chat),
                      // The journal takes half the width, up to 420 px.
                      SizedBox(width: math.min(420, constraints.maxWidth / 2), child: log),
                    ],
                  ),
                )
              : (state.pane == SandboxPane.chat ? chat : log),
        ),
      ],
    );
  }
}

/// The test conversation, the suggested messages and the field to write one.
class _ChatPane extends StatelessWidget {
  const _ChatPane({required this.state, required this.input, required this.onSend, required this.onTap});

  final SandboxState state;
  final TextEditingController input;
  final ValueChanged<String> onSend;
  final void Function(String id, String title) onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final desktop = context.isDesktop;
    final suggestions = [
      l.sandboxSuggestionPrice,
      l.sandboxSuggestionCity,
      l.sandboxSuggestionGold,
      l.sandboxSuggestionUnknownCity,
      l.sandboxSuggestionExchange,
      l.sandboxSuggestionSunday,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _Thread(state: state, onTap: onTap)),
        CodChipStrip(
          top: 4,
          chips: [
            for (final text in suggestions)
              // `dir="auto"`: a suggestion in Arabic letters reads from the right.
              Directionality(
                textDirection: autoDirection(text, fallback: Directionality.of(context)),
                child: CodChip(label: text, onTap: () => onSend(text)),
              ),
          ],
        ),
        Container(
          padding: desktop
              ? const EdgeInsets.symmetric(horizontal: CodSpace.space8, vertical: 14)
              : const EdgeInsets.fromLTRB(CodSpace.space4, CodSpace.space3, CodSpace.space4, CodSpace.space4),
          decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
          child: Row(
            spacing: CodSpace.space2,
            children: [
              Expanded(
                child: CodTextField(
                  semanticLabel: l.sandboxInputLabel,
                  placeholder: l.sandboxInputPlaceholder,
                  controller: input,
                  onSubmitted: onSend,
                ),
              ),
              _SendButton(label: l.sandboxSend, onTap: () => onSend(input.text)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The round « Envoyer » button, 48 px, in the brand colour.
class _SendButton extends StatelessWidget {
  const _SendButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return CodPressable(
      onTap: onTap,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(CodSpace.radiusFull),
      builder: (context, state) => Container(
        width: CodProto.inputH,
        height: CodProto.inputH,
        decoration: BoxDecoration(color: state.hovered ? c.brandPrimaryHover : c.brandPrimary, shape: BoxShape.circle),
        child: Center(child: CodIcon(CodIcons.send, color: c.onBrandPrimary, mirror: true)),
      ),
    );
  }
}

/// The messages, sticking to the bottom of the pane like a chat does: a short conversation sits right above the suggestions.
class _Thread extends StatelessWidget {
  const _Thread({required this.state, required this.onTap});

  final SandboxState state;
  final void Function(String id, String title) onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final desktop = context.isDesktop;
    // `.thread`: 16 px above and below on a wide window; 12 above and 16 below on a phone.
    final top = desktop ? CodSpace.space4 : CodSpace.space3;
    final side = desktop ? CodSpace.space8 : CodSpace.space4;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        reverse: true,
        padding: EdgeInsets.fromLTRB(side, top, side, CodSpace.space4),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(0, constraints.maxHeight - top - CodSpace.space4)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              for (final message in state.messages)
                switch (message.sender) {
                  SandboxSender.customer => CodMessageBubble(
                    side: CodMessageSide.incoming,
                    child: CodAutoText(message.text, expand: false, style: CodText.bodyLg.copyWith(color: c.text)),
                  ),
                  SandboxSender.ai => CodMessageBubble(
                    side: CodMessageSide.ai,
                    who: l.whoAi,
                    child: switch (message.choices) {
                      // The seller plays the customer: tapping a choice sends it as she would on her phone.
                      final choices? => CodChoices(
                        text: message.text,
                        choices: [for (final item in choices.items) (title: item.title, description: item.description)],
                        listButton: choices.listButton,
                        onTap: (i) => onTap(choices.items[i].id, choices.items[i].title),
                      ),
                      null => CodAutoText(message.text, expand: false, style: CodText.bodyLg.copyWith(color: c.text)),
                    },
                  ),
                  SandboxSender.note => _Note(note: message.note!),
                },
              if (state.typing)
                CodMessageBubble(side: CodMessageSide.ai, child: CodTypingDots(semanticLabel: l.sandboxAiTyping)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The line under an answer: what became of the question.
class _Note extends StatelessWidget {
  const _Note({required this.note});

  final SandboxNote note;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final (text, color, icon) = switch (note) {
      SandboxNote.newChat => (l.sandboxNewChat, c.textMuted, CodIcons.flask),
      SandboxNote.blocked => (l.sandboxNoteBlocked, c.danger, CodIcons.shield),
      SandboxNote.routedToHuman => (l.sandboxNoteRouted, c.warning, CodIcons.inbox),
      SandboxNote.unknownCity => (l.sandboxNoteCity, c.info, CodIcons.city),
      SandboxNote.unknownQuestion => (l.sandboxNoteUnknown, c.info, CodIcons.bell),
    };
    return CodSystemEvent(text: text, color: color, icon: CodIcon(icon, size: 12, color: color));
  }
}

/// The journal of the AI: every tool it used and every check, the latest on top.
class _LogPane extends StatelessWidget {
  const _LogPane({required this.entries});

  final List<SandboxLogEntry> entries;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final desktop = context.isDesktop;
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: desktop ? BoxDecoration(border: BorderDirectional(start: BorderSide(color: c.border))) : null,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(desktop ? CodSpace.space8 : CodSpace.space4, CodSpace.space3, desktop ? CodSpace.space8 : CodSpace.space4, desktop ? CodSpace.space8 : CodSpace.space6),
        child: entries.isEmpty
            ? CodEmptyState(icon: CodIcons.doc, title: l.sandboxLogEmptyTitle, message: l.sandboxLogEmptyHint)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: CodSpace.space2,
                children: [for (final entry in entries) _LogCard(entry: entry)],
              ),
      ),
    );
  }
}

class _LogCard extends StatelessWidget {
  const _LogCard({required this.entry});

  final SandboxLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return CodMessageEnter(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: 10),
        decoration: BoxDecoration(color: c.surface, border: Border.all(color: c.border), borderRadius: BorderRadius.circular(CodSpace.radiusLg)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Row(
              spacing: CodSpace.space2,
              children: [
                Expanded(child: Text(entry.tool, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.code.copyWith(color: c.ai))),
                CodTag(label: entry.ok ? l.sandboxLogPassed : l.sandboxLogBlocked, tone: entry.ok ? CodTagTone.success : CodTagTone.danger),
              ],
            ),
            Text(entry.result, style: CodText.bodySm.copyWith(color: c.text)),
            Text(context.ltr(entry.time), style: CodText.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()])),
          ],
        ),
      ),
    );
  }
}

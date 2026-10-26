import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/bidi.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../data/models/customer.dart';
import '../../data/models/escalation.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_auto_text.dart';
import '../../ui/components/cod_avatar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_pill.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_segmented.dart';
import '../../ui/components/cod_switch.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/labels/time_labels.dart';
import '../../ui/style/status_style.dart';
import '../rules/rules_state.dart';
import 'questions_state.dart';

/// One question of the AI (`EscalationCard`): who asked what, why the AI stopped, and the answer being written.
class QuestionCard extends ConsumerWidget {
  const QuestionCard({super.key, required this.question});

  final Escalation question;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final state = ref.watch(questionsControllerProvider);
    final controller = ref.read(questionsControllerProvider.notifier);
    final conversation = ref.watch(conversationsByIdProvider)[question.conversationId];
    final customer = ref.watch(customersByIdProvider)[conversation?.customerId];
    final reason = escalationReasonStyle(c, question.reason);
    final scope = state.scope ?? question.scope;
    final draft = state.draft;
    const gap = SizedBox(height: CodSpace.space4);

    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CodPill(label: question.reason.label(l), icon: reason.icon, fg: reason.tone.fg, bg: reason.tone.bg),
              const Spacer(),
              Text(timeAgo(l, question.at, ref.watch(clockProvider)), style: CodText.caption.copyWith(color: c.textMuted)),
            ],
          ),
          gap,
          _CustomerRow(
            customer: customer,
            onOpenConversation: conversation == null ? null : () => context.openConversation(conversation.id),
          ),
          gap,
          _Quote(question: question),
          gap,
          Text(question.summaryIn(formatLanguage), style: CodText.bodySm.copyWith(color: c.textMuted)),
          if (question.reason == EscalationReason.blocked && question.blockedDraft != null) ...[
            gap,
            _BlockedDraft(
              draft: question.blockedDraft!,
              onManage: () {
                ref.read(highlightedBannedPhraseProvider.notifier).set(question.blockedDraft!.word);
                context.openScreen(AppScreen.rules);
              },
            ),
          ],
          if (question.reason == EscalationReason.city && question.city != null) ...[
            gap,
            _CityBox(
              city: question.city!,
              fee: state.cityFee,
              delay: state.cityDelay,
              add: state.cityAdd,
              onFee: controller.setCityFee,
              onDelay: controller.setCityDelay,
              onToggleAdd: controller.toggleCityAdd,
            ),
          ],
          if (question.reason == EscalationReason.complaint) ...[gap, const _ComplaintNote()],
          gap,
          Text(l.questionYourReply, style: CodText.label.copyWith(color: c.text)),
          const SizedBox(height: CodSpace.space2),
          for (final suggestion in question.suggestions) ...[
            _Suggestion(text: suggestion.text, onTap: () => controller.setDraft(suggestion.text)),
            const SizedBox(height: 6),
          ],
          _DraftField(text: draft, onChanged: controller.setDraft),
          if (draft.trim().isNotEmpty) ...[gap, _Preview(text: question.adaptedReply(draft), adapted: question.isSuggestion(draft.trim()))],
          gap,
          Text(l.questionRememberTitle, style: CodText.label.copyWith(color: c.text)),
          const SizedBox(height: CodSpace.space2),
          CodSegmented<AnswerScope>(
            segments: [
              CodSegment(value: AnswerScope.general, label: l.questionRememberAll),
              CodSegment(value: AnswerScope.particular, label: l.questionParticular),
            ],
            selected: scope,
            onChanged: controller.setScope,
          ),
          const SizedBox(height: CodSpace.space2),
          Text(
            scope == AnswerScope.general ? l.questionScopeGeneral : l.questionScopeParticular,
            style: CodText.caption.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({required this.customer, required this.onOpenConversation});

  final Customer? customer;
  final VoidCallback? onOpenConversation;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      return Row(
      children: [
        customer == null
            ? const CodAvatar.neutral(initials: 'BS')
            : CodAvatar(initials: customer!.initials, tone: avatarTone(customer!.avatarHue)),
        const SizedBox(width: CodSpace.space3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(customer?.name ?? l.questionSandboxCustomer, style: CodText.label.copyWith(color: c.text)),
              Text(customer?.city ?? l.homeSandboxWho, style: CodText.caption.copyWith(color: c.textMuted)),
            ],
          ),
        ),
        // The name takes what is left (`grow`); the button keeps its width, within 60 % of the row so a wide font cannot push the name out.
        if (onOpenConversation != null)
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width * 0.6),
            child: CodButton(
              label: l.questionSeeConversation,
              size: CodButtonSize.small,
              variant: CodButtonVariant.ghost,
              onPressed: onOpenConversation,
            ),
          ),
      ],
    );
    });
  }
}

/// What the customer wrote, in her words, with the translation.
class _Quote extends StatelessWidget {
  const _Quote({required this.question});

  final Escalation question;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    // Under her words, what they mean in the seller's language: the Arabic text of the question when the app is in Arabic.
    final arabic = formatLanguage == 'ar' ? question.questionAr : null;
    final meaning = arabic ?? question.translation;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: CodSpace.space3),
      decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CodOverline(l.questionWrote),
          const SizedBox(height: 6),
          CodAutoText(
            '«$nbsp${question.question}$nbsp»',
            style: CodText.bodyLg.copyWith(color: c.text, fontSize: 17, height: 26 / 17),
          ),
          if (meaning != null && meaning != question.question) ...[
            const SizedBox(height: 6),
            Text(
              meaning,
              style: CodText.bodySm.copyWith(color: c.textMuted, height: 18 / 13),
            ),
          ],
        ],
      ),
    );
  }
}

/// The reply the pre-send check stopped, with the banned phrase struck through.
class _BlockedDraft extends StatelessWidget {
  const _BlockedDraft({required this.draft, required this.onManage});

  final BlockedDraft draft;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final text = CodText.bodyLg.copyWith(color: c.text, fontSize: 15, height: 22 / 15);
    return Container(
      padding: const EdgeInsets.all(CodSpace.space3),
      decoration: BoxDecoration(
        border: Border.all(color: c.danger),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CodIcon(CodIcons.shield, size: CodSize.iconSm, color: c.danger),
              const SizedBox(width: CodSpace.space2),
              Expanded(
                child: Text(l.questionBlockedTitle, style: CodText.label.copyWith(color: c.danger)),
              ),
            ],
          ),
          const SizedBox(height: CodSpace.space2),
          Text.rich(
            TextSpan(
              style: text,
              children: [
                TextSpan(text: draft.before),
                TextSpan(
                  text: draft.word,
                  style: TextStyle(
                    color: c.danger,
                    backgroundColor: c.dangerSoft,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: c.danger,
                  ),
                ),
                TextSpan(text: draft.after),
              ],
            ),
            textDirection: autoDirection(draft.before + draft.word + draft.after, fallback: Directionality.of(context)),
          ),
          const SizedBox(height: CodSpace.space2),
          Text(draft.reason != null ? l.questionBlockedReason(draft.reason!) : l.questionBlockedWord(draft.word), style: CodText.caption.copyWith(color: c.textMuted)),
          const SizedBox(height: CodSpace.space2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: CodPressable(
              onTap: onManage,
              borderRadius: BorderRadius.circular(CodSpace.radiusMd),
              semanticLabel: l.questionManageBanned,
              scaleOnPress: false,
              builder: (context, state) => ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: CodSize.touchTarget),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      l.questionManageBanned,
                      style: CodText.bodySm.copyWith(color: c.link, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An unknown city: fee, delay and the choice to add it to the table while answering (`InlineCityAdd`).
class _CityBox extends StatelessWidget {
  const _CityBox({
    required this.city,
    required this.fee,
    required this.delay,
    required this.add,
    required this.onFee,
    required this.onDelay,
    required this.onToggleAdd,
  });

  final String city;
  final String fee;
  final String delay;
  final bool add;
  final ValueChanged<String> onFee;
  final ValueChanged<String> onDelay;
  final VoidCallback onToggleAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(CodSpace.space3),
      decoration: BoxDecoration(color: c.infoSoft, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CodIcon(CodIcons.city, size: CodSize.iconSm, color: c.info),
              const SizedBox(width: CodSpace.space2),
              Expanded(
                child: Text(l.questionCityMissing(city), style: CodText.label.copyWith(color: c.info)),
              ),
            ],
          ),
          const SizedBox(height: CodSpace.space3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: CodTextField(
                  label: l.questionCityFee,
                  suffix: l.unitDh,
                  keyboardType: TextInputType.number,
                  initialValue: fee,
                  onChanged: onFee,
                ),
              ),
              const SizedBox(width: CodSpace.space3),
              Expanded(
                child: CodTextField(label: l.questionCityDelay, initialValue: delay, onChanged: onDelay),
              ),
            ],
          ),
          const SizedBox(height: CodSpace.space3),
          CodPressable(
            onTap: onToggleAdd,
            borderRadius: BorderRadius.circular(CodSpace.radiusMd),
            semanticLabel: l.questionCityAdd(city),
            toggled: add,
            scaleOnPress: false,
            builder: (context, state) => ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: CodSize.touchTarget),
                child: Row(
                  children: [
                    CodSwitch(value: add, onChanged: (_) => onToggleAdd(), semanticLabel: l.questionCityAdd(city)),
                    const SizedBox(width: CodSpace.space3),
                    Expanded(
                      child: Text(l.questionCityAdd(city), style: CodText.bodySm.copyWith(color: c.text)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComplaintNote extends StatelessWidget {
  const _ComplaintNote();

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: 10),
      decoration: BoxDecoration(color: c.dangerSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          CodIcon(CodIcons.inbox, size: CodSize.iconSm, color: c.danger),
          const SizedBox(width: CodSpace.space2),
          Expanded(
            child: Text(l.questionComplaintNote, style: CodText.bodySm.copyWith(color: c.danger)),
          ),
        ],
      ),
    );
  }
}

/// A ready-made answer the seller can pick (`chip` with wrapping text).
class _Suggestion extends StatelessWidget {
  const _Suggestion({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return CodPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      semanticLabel: text,
      scaleOnPress: false,
      builder: (context, state) => ExcludeSemantics(
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: CodSpace.space2),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            text,
            style: CodText.bodySm.copyWith(color: c.text, fontWeight: FontWeight.w600, height: 18 / 13),
          ),
        ),
      ),
    );
  }
}

/// The answer field: the text lives in [QuestionsController]; a suggestion or a reset replaces what is typed.
class _DraftField extends StatefulWidget {
  const _DraftField({required this.text, required this.onChanged});

  final String text;
  final ValueChanged<String> onChanged;

  @override
  State<_DraftField> createState() => _DraftFieldState();
}

class _DraftFieldState extends State<_DraftField> {
  late final _controller = TextEditingController(text: widget.text);

  @override
  void didUpdateWidget(_DraftField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != _controller.text) _controller.text = widget.text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CodTextField(
      controller: _controller,
      semanticLabel: l.questionYourReply,
      placeholder: l.questionReplyPlaceholder,
      multiline: true,
      onChanged: widget.onChanged,
    );
  }
}

/// « Ce que la cliente recevra »: the answer as the AI will send it.
class _Preview extends StatelessWidget {
  const _Preview({required this.text, required this.adapted});

  final String text;
  final bool adapted;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(CodSpace.space3),
      decoration: BoxDecoration(color: c.aiSoft, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CodOverline(l.questionPreviewTitle, color: c.ai),
          const SizedBox(height: 6),
          CodAutoText(
            text,
            style: CodText.body.copyWith(color: c.text, height: 22 / 15),
          ),
          const SizedBox(height: 6),
          Text(adapted ? l.questionPreviewAdapted : l.questionPreviewWillAdapt, style: CodText.caption.copyWith(color: c.textMuted)),
        ],
      ),
    );
  }
}

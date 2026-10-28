import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../data/models/escalation.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/display_text.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_list_state.dart';
import '../../ui/components/cod_ring_bubble.dart';
import '../../ui/components/cod_skeleton_card.dart';
import 'question_actions.dart';
import 'question_stack.dart';
import 'questions_state.dart';

/// « Questions de l’IA »: one question at a time with the next ones stacked behind, and the answer to write.
class QuestionsScreen extends ConsumerStatefulWidget {
  const QuestionsScreen({super.key, this.questionId});

  /// From `/questions?id=e2`: the question to open; none opens the first.
  final String? questionId;

  @override
  ConsumerState<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends ConsumerState<QuestionsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void didUpdateWidget(QuestionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // After the frame: a provider cannot change while the tree is being built.
    if (oldWidget.questionId != widget.questionId) WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  /// The question the address names was found in the list (until then the first one is shown).
  bool _found = false;

  /// Arriving on the screen shows the requested question (or the first) with an empty answer (`openEsc`).
  void _open() {
    if (!mounted) return;
    final questions = ref.read(escalationsProvider).value ?? const <Escalation>[];
    final index = questions.indexWhere((q) => q.id == widget.questionId);
    _found = index >= 0;
    ref.read(questionsControllerProvider.notifier).open(index < 0 ? 0 : index);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final questions = ref.watch(escalationsProvider).value ?? const <Escalation>[];
    // Named by the address but not in the list yet (it arrives a moment after a notification): show it as soon as it is there.
    if (!_found && widget.questionId != null && questions.any((q) => q.id == widget.questionId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open());
    }
    final display = ref.watch(listDisplayProvider);
    final state = ref.watch(questionsControllerProvider);
    final index = clampedIndex(state, questions.length);
    final desktop = context.isDesktop;
    final showCards = display == ListDisplay.normal && questions.isNotEmpty;
    final empty = display == ListDisplay.empty || (display == ListDisplay.normal && questions.isEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navQuestions,
          actions: [if (questions.isNotEmpty) CodTag(label: l.questionsPending(questions.length), tone: CodTagTone.warning)],
        ),
        Expanded(
          child: CodBody(
            // `wrap c`: a 640 px column, centred on desktop.
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: desktop ? 640 : double.infinity),
                child: switch (display) {
                  ListDisplay.loading => const Padding(
                    padding: EdgeInsets.only(top: CodSpace.space2),
                    child: CodSkeletonCard(height: 420),
                  ),
                  ListDisplay.error => _ErrorState(onRetry: () => ref.read(listDisplayProvider.notifier).set(ListDisplay.normal)),
                  _ when empty => const _EmptyState(),
                  _ when showCards => QuestionStack(questions: questions, index: index),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
          ),
        ),
        if (showCards)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: desktop ? CodSpace.space8 : CodSpace.space4,
              vertical: desktop ? 14 : CodSpace.space3,
            ).copyWith(bottom: desktop ? 14 : CodSpace.space4),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Align(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: desktop ? 640 : double.infinity),
                child: _SendButton(question: questions[index]),
              ),
            ),
          ),
      ],
    );
  }
}

class _SendButton extends ConsumerWidget {
  const _SendButton({required this.question});

  final Escalation question;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final addCity = question.reason == EscalationReason.city && question.city != null && ref.watch(questionsControllerProvider).cityAdd;
    return CodButton(
      label: addCity ? l.questionSendAddCity(question.city!) : l.questionSend,
      icon: CodIcons.send,
      mirrorIcon: true,
      size: CodButtonSize.large,
      loading: ref.watch(sendingAnswerProvider),
      onPressed: () => sendAnswer(context, ref, question),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(CodSpace.space6, 72, CodSpace.space6, 40),
      child: Column(
        children: [
          const CodRingBubble(width: 140),
          const SizedBox(height: 10),
          Text(
            l.questionsEmptyTitle,
            textAlign: TextAlign.center,
            style: context.display(CodText.titleSm).copyWith(color: c.text),
          ),
          const SizedBox(height: 10),
          Text(
            l.questionsEmptyText,
            textAlign: TextAlign.center,
            style: CodText.body.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: 10),
          CodButton(
            label: l.questionsSeeLearned,
            icon: CodIcons.book,
            variant: CodButtonVariant.outline,
            onPressed: () => context.openScreen(AppScreen.learned),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space6, vertical: 40),
      child: Column(
        children: [
          CodIcon(CodIcons.alert, size: CodSize.iconLg, color: c.danger),
          const SizedBox(height: 10),
          Text(
            l.questionsLoadError,
            textAlign: TextAlign.center,
            style: context.display(CodText.titleSm).copyWith(color: c.text),
          ),
          const SizedBox(height: 10),
          CodButton(label: l.actionRetry, variant: CodButtonVariant.outline, onPressed: onRetry),
        ],
      ),
    );
  }
}

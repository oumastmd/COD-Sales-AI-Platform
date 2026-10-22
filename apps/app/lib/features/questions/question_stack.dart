import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/escalation.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import 'question_card.dart';
import 'questions_state.dart';

/// The queue (`EscalationStack`): « Question 1 sur 4 », progress dots, previous and next, and the current card
/// with the next ones peeking out behind it.
class QuestionStack extends ConsumerWidget {
  const QuestionStack({super.key, required this.questions, required this.index});

  final List<Escalation> questions;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final controller = ref.read(questionsControllerProvider.notifier);
    final behind = questions.length - index - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: CodSpace.space1, bottom: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(l.questionPosition(index + 1, questions.length), style: CodText.bodySm.copyWith(color: c.textMuted)),
              ),
              _Dots(count: questions.length, current: index),
              const SizedBox(width: CodSpace.space2),
              CodIconButton(
                icon: CodIcons.chevronLeft,
                semanticLabel: l.questionPrev,
                onPressed: index == 0 ? null : () => controller.open(index - 1),
              ),
              CodIconButton(
                icon: CodIcons.chevronRight,
                semanticLabel: l.questionNext,
                onPressed: index >= questions.length - 1 ? null : () => controller.open(index + 1),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (behind > 1) const _Peek(inset: 28, top: 20, opacity: 0.45),
              if (behind > 0) const _Peek(inset: 14, top: 10, opacity: 0.7),
              QuestionCard(key: ValueKey(questions[index].id), question: questions[index]),
            ],
          ),
        ),
      ],
    );
  }
}

/// A card waiting behind the current one: the same outline, shifted down and faded.
class _Peek extends StatelessWidget {
  const _Peek({required this.inset, required this.top, required this.opacity});

  final double inset;
  final double top;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Positioned.directional(
      textDirection: Directionality.of(context),
      start: inset,
      end: inset,
      top: top,
      bottom: -top,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: opacity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.border),
              borderRadius: BorderRadius.circular(CodSpace.radiusLg),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            AnimatedContainer(
              duration: CodMotion.of(context, CodMotion.durationFast),
              width: i == current ? 20 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == current ? c.brandPrimary : c.border,
                borderRadius: BorderRadius.circular(CodSpace.radiusFull),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

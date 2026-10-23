import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../data/models/knowledge.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_highlight.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/labels/event_labels.dart';
import '../../ui/labels/time_labels.dart';
import 'learned_actions.dart';
import 'learned_state.dart';

/// An answer kept for all customers (`KnowledgeCard`): the question, the answer the AI reuses, where it came from, and
/// the way to correct or remove it. The answer turns into a field in place while it is corrected.
class LearnedCard extends ConsumerWidget {
  const LearnedCard({super.key, required this.answer});

  final LearnedAnswer answer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final now = ref.watch(clockProvider);
    final editing = ref.watch(editingLearnedProvider) == answer.id;
    final highlighted = ref.watch(lastLearnedIdProvider) == answer.id;

    return CodHighlight(
      active: highlighted,
      radius: CodSpace.radiusLg,
      child: CodCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CodSpace.space2,
          children: [
            Row(
              spacing: CodSpace.space2,
              children: [
                Expanded(child: CodOverline(l.learnedQuestion)),
                if (answer.isNew) CodTag(label: l.learnedNew, tone: CodTagTone.success),
                Text(l.learnedUses('${answer.uses}'), style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
            Text(answer.question, style: CodText.label.copyWith(color: c.text)),
            if (editing)
              _AnswerEditor(answer: answer)
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: 10),
                decoration: BoxDecoration(color: c.aiSoft, borderRadius: BorderRadius.circular(CodSpace.radiusMd)),
                child: Text(answer.answer, style: CodText.body.copyWith(color: c.text)),
              ),
            Row(
              spacing: CodSpace.space2,
              children: [
                Expanded(
                  child: Text(
                    l.learnedFooter(learnedSource(l, answer), dayOrDate(l, answer.date, now)),
                    style: CodText.caption.copyWith(color: c.textMuted),
                  ),
                ),
                CodButton(
                  label: l.learnedEdit,
                  icon: CodIcons.pencil,
                  variant: CodButtonVariant.ghost,
                  size: CodButtonSize.small,
                  onPressed: () => startEditing(ref, answer),
                ),
                CodButton(
                  label: l.learnedDelete,
                  icon: CodIcons.trash,
                  showLabel: false,
                  variant: CodButtonVariant.dangerGhost,
                  size: CodButtonSize.small,
                  onPressed: () => deleteAnswer(context, ref, answer),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The field that replaces the answer while it is corrected, with « Enregistrer » and « Annuler ».
class _AnswerEditor extends ConsumerStatefulWidget {
  const _AnswerEditor({required this.answer});

  final LearnedAnswer answer;

  @override
  ConsumerState<_AnswerEditor> createState() => _AnswerEditorState();
}

class _AnswerEditorState extends ConsumerState<_AnswerEditor> {
  late final _draft = TextEditingController(text: widget.answer.answer);

  @override
  void initState() {
    super.initState();
    _draft.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CodSpace.space2,
      children: [
        CodTextField(semanticLabel: l.learnedAnswerField, controller: _draft, multiline: true),
        Row(
          spacing: CodSpace.space2,
          children: [
            // An empty answer would leave the AI nothing to say: it cannot be saved.
            CodButton(
              label: l.learnedSave,
              size: CodButtonSize.small,
              onPressed: _draft.text.trim().isEmpty ? null : () => saveAnswer(context, ref, widget.answer, _draft.text),
            ),
            CodButton(label: l.learnedCancel, variant: CodButtonVariant.ghost, size: CodButtonSize.small, onPressed: () => stopEditing(ref)),
          ],
        ),
      ],
    );
  }
}

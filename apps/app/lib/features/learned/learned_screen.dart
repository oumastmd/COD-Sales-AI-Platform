import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../data/models/knowledge.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_list_state.dart';
import '../../ui/components/cod_states.dart';
import '../../ui/components/cod_text_field.dart';
import 'learned_card.dart';
import 'learned_state.dart';

/// « Ce que l’IA a appris »: every answer the seller chose to keep for all customers, newest first. They can be searched,
/// corrected in place and removed (with 5 seconds to change their mind).
class LearnedScreen extends ConsumerStatefulWidget {
  const LearnedScreen({super.key});

  @override
  ConsumerState<LearnedScreen> createState() => _LearnedScreenState();
}

class _LearnedScreenState extends ConsumerState<LearnedScreen> {
  late final _search = TextEditingController(text: ref.read(learnedSearchProvider));

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final answers = ref.watch(learnedProvider).value ?? const <LearnedAnswer>[];
    final shown = searchLearned(answers, ref.watch(learnedSearchProvider));
    final display = ref.watch(listDisplayProvider);

    final empty = CodEmptyState(icon: CodIcons.book, title: l.learnedEmptyTitle, message: l.learnedEmptyHint);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(title: l.navLearned, actions: [CodTag(label: l.learnedCount(answers.length), tone: CodTagTone.ai)]),
        // The search row keeps its 16 px margins on a wide window too.
        Padding(
          padding: const EdgeInsets.fromLTRB(CodSpace.space4, 0, CodSpace.space4, CodSpace.space2),
          child: CodTextField(
            semanticLabel: l.learnedSearchLabel,
            placeholder: l.learnedSearchPlaceholder,
            prefixIcon: CodIcons.search,
            controller: _search,
            onChanged: ref.read(learnedSearchProvider.notifier).set,
          ),
        ),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.isDesktop ? 880 : double.infinity),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.learnedIntro, style: CodText.bodySm.copyWith(color: c.textMuted)),
                  const SizedBox(height: CodSpace.space3),
                  switch (display) {
                    ListDisplay.loading => const Column(spacing: CodSpace.space3, children: [CodSkeleton(height: 120), CodSkeleton(height: 120)]),
                    ListDisplay.error => CodEmptyState(
                      title: l.learnedLoadError,
                      action: CodButton(
                        label: l.actionRetry,
                        variant: CodButtonVariant.outline,
                        onPressed: () => ref.read(listDisplayProvider.notifier).set(ListDisplay.normal),
                      ),
                    ),
                    ListDisplay.empty => empty,
                    ListDisplay.normal when shown.isEmpty => empty,
                    ListDisplay.normal => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: CodSpace.space3,
                      children: [for (final answer in shown) LearnedCard(key: ValueKey(answer.id), answer: answer)],
                    ),
                  },
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

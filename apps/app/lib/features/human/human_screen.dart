import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../data/models/escalation.dart';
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
import 'human_card.dart';
import 'human_state.dart';

/// « À traiter par un humain »: exchanges, returns and complaints the AI hands over instead of promising anything.
class HumanScreen extends ConsumerWidget {
  const HumanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final open = openRequests(ref.watch(humanRequestsProvider).value ?? const <HumanRequest>[]);
    final filter = ref.watch(humanFilterProvider);
    final shown = [for (final r in open) if (filter.matches(r)) r];
    final customers = ref.watch(customersByIdProvider);
    final conversations = ref.watch(conversationsByIdProvider);
    final display = ref.watch(listDisplayProvider);

    final empty = CodEmptyState(icon: CodIcons.check, iconColor: c.success, title: l.humanEmptyTitle, message: l.humanEmptyHint);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(title: l.navHuman),
        CodChipStrip(
          chips: [
            for (final f in HumanFilter.values)
              CodChip(
                label: f.label(l),
                count: open.where(f.matches).length,
                selected: filter == f,
                onTap: () => ref.read(humanFilterProvider.notifier).set(f),
              ),
          ],
        ),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.isDesktop ? 880 : double.infinity),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    spacing: CodSpace.space2,
                    children: [
                      CodIcon(CodIcons.shield, size: CodSize.iconSm, color: c.textMuted),
                      Expanded(child: Text(l.humanIntro, style: CodText.bodySm.copyWith(color: c.textMuted))),
                    ],
                  ),
                  const SizedBox(height: CodSpace.space3),
                  switch (display) {
                    ListDisplay.loading => const Column(spacing: CodSpace.space3, children: [CodSkeleton(height: 150), CodSkeleton(height: 150)]),
                    ListDisplay.error => CodEmptyState(
                      title: l.humanLoadError,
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
                      children: [
                        for (final request in shown)
                          HumanCard(key: ValueKey(request.id), request: request, customer: customers[conversations[request.conversationId]?.customerId]),
                      ],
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

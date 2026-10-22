import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../core/clock.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_list_state.dart';
import '../../ui/components/cod_states.dart';
import 'order_card.dart';
import 'orders_state.dart';

/// The order list of the mobile screen: the cards of the selected tab, newest first.
class OrdersList extends ConsumerWidget {
  const OrdersList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(clockProvider);
    final tab = ref.watch(orderTabProvider);
    final visible = [
      for (final order in ref.watch(ordersByAgeProvider))
        if (tab.matches(order, now)) order,
    ];
    return CodListStateView(
      display: ref.watch(listDisplayProvider),
      isEmpty: visible.isEmpty,
      skeleton: const _OrdersSkeleton(),
      emptyIcon: CodIcons.bag,
      emptyTitle: l.ordersEmptyTitle,
      errorTitle: l.ordersLoadError,
      onRetry: () => ref.read(listDisplayProvider.notifier).set(ListDisplay.normal),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(CodSpace.space4, 0, CodSpace.space4, CodSpace.space6),
        itemCount: visible.length,
        separatorBuilder: (context, index) => const SizedBox(height: CodSpace.space3),
        itemBuilder: (context, index) => OrderCard(key: ValueKey(visible[index].id), order: visible[index]),
      ),
    );
  }
}

/// Three cards while the list loads (`skel`, 140 px).
class _OrdersSkeleton extends StatelessWidget {
  const _OrdersSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(CodSpace.space4, 0, CodSpace.space4, CodSpace.space6),
    child: Column(
      children: [
        CodSkeleton(height: 140),
        SizedBox(height: CodSpace.space3),
        CodSkeleton(height: 140),
        SizedBox(height: CodSpace.space3),
        CodSkeleton(height: 140),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../data/models/order.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_badge.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/style/status_style.dart';
import 'orders_state.dart';

extension OrderTabStyle on OrderTab {
  String label(AppLocalizations l) => status?.label(l) ?? l.ordersTabStuck;

  /// Colour of the dot before the label: red for « Bloquées », the colour of the status otherwise.
  Color dotColor(CodColors c) => status == null ? c.danger : orderStatusTone(c, status!).fg;
}

/// The tabs of the orders screen (`chips` with `role="tab"`): « Bloquées » and the 12 statuses, each with its count.
class OrderTabs extends ConsumerWidget {
  const OrderTabs({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final selected = ref.watch(orderTabProvider);
    final orders = ref.watch(ordersProvider).value ?? const <Order>[];
    final now = ref.watch(clockProvider);
    final margin = context.isDesktop ? CodSpace.space8 : CodSpace.space4;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // 6 / 10 px around 36 px chips; ours are 44 px high with 4 px of touch area on each side.
      padding: EdgeInsets.fromLTRB(margin, 2, margin, 6),
      child: Row(
        children: [
          for (final tab in OrderTab.all) ...[
            CodChip(
              label: tab.label(l),
              count: orders.where((o) => tab.matches(o, now)).length,
              selected: tab == selected,
              leading: CodDot(color: tab.dotColor(c)),
              onTap: () => ref.read(orderTabProvider.notifier).set(tab),
            ),
            const SizedBox(width: CodSpace.space2),
          ],
        ],
      ),
    );
  }
}

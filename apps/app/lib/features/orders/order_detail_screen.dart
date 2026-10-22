import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formats.dart';
import '../../data/models/city.dart';
import '../../data/models/conversation.dart';
import '../../data/models/order.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_pill.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/style/status_style.dart';
import '../validation/validation_actions.dart';
import 'order_actions.dart';
import 'order_detail_cards.dart';

/// « Commande #1045 »: where the order stands, who ordered what, the courier, what it cost and what happened to it.
/// The bar below changes its status, or validates it when it waits for that.
class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final int? orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final orders = ref.watch(ordersProvider).value ?? const <Order>[];
    if (orders.isEmpty) return const SizedBox.shrink();
    // An address that names no order shows the newest one.
    final order = orders.where((o) => o.id == orderId).firstOrNull ?? orders.first;
    final customer = ref.watch(customersByIdProvider)[order.customerId];
    final tone = orderStatusTone(c, order.status);
    final desktop = context.isDesktop;

    final others = orders.where((o) => o.customerId == order.customerId && o.id != order.id).length;
    final delivered = orders.where((o) => o.customerId == order.customerId && (o.status == OrderStatus.delivered || o.status == OrderStatus.paid)).length;
    final city = (ref.watch(citiesProvider).value ?? const <City>[]).where((x) => x.name == customer?.city).firstOrNull;
    final conversation = (ref.watch(conversationsProvider).value ?? const <Conversation>[]).where((x) => x.customerId == order.customerId).firstOrNull;

    final left = <Widget>[
      if (customer != null)
        OrderCustomerCard(
          order: order,
          customer: customer,
          history: others > 0 ? l.orderHistoryNth(others + 1, delivered) : l.orderHistoryFirst,
          conversationId: conversation?.id,
        ),
      const SizedBox(height: CodSpace.space3),
      OrderRecapCard(order: order, city: customer?.city ?? '', delay: deliveryLabel(city?.deliveryHours ?? 48)),
    ];
    final right = <Widget>[
      OrderCourierCard(order: order),
      const SizedBox(height: CodSpace.space3),
      OrderCostCard(order: order),
      const SizedBox(height: CodSpace.space3),
      OrderHistoryCard(order: order),
    ];

    final next = order.status.next;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: '${l.navOrder} #${order.id}',
          actions: [CodPill(label: order.status.label(l), fg: tone.fg, bg: tone.bg, icon: orderStatusIcon(order.status))],
        ),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: desktop ? 880 : double.infinity),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OrderProgress(order: order),
                  const SizedBox(height: CodSpace.space3),
                  // `hgrid`: two columns at 1.5 to 1 on a wide window; on a narrow one they follow each other with no space between.
                  if (desktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 28,
                      children: [
                        Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: left)),
                        Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: right)),
                      ],
                    )
                  else
                    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...left, ...right]),
                ],
              ),
            ),
          ),
        ),
        Container(
          padding: desktop ? const EdgeInsets.symmetric(horizontal: CodSpace.space8, vertical: 14) : const EdgeInsets.fromLTRB(CodSpace.space4, CodSpace.space3, CodSpace.space4, CodSpace.space4),
          decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
          child: Row(
            spacing: CodSpace.space2,
            children: [
              CodButton(label: l.orderChangeStatus, variant: CodButtonVariant.outline, onPressed: () => askOrderStatus(context, ref, order)),
              if (order.status == OrderStatus.toValidate)
                Expanded(
                  child: CodButton(
                    label: l.validationCta,
                    icon: CodIcons.check,
                    iconSize: CodSize.iconMd,
                    block: true,
                    minHeight: 52,
                    onPressed: () => validateOrder(context, ref, order.id),
                  ),
                )
              else if (next != null)
                Expanded(
                  child: CodButton(
                    label: l.orderNext(next.label(l)),
                    block: true,
                    minHeight: 52,
                    onPressed: () => changeOrderStatus(context, ref, order.id, next),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

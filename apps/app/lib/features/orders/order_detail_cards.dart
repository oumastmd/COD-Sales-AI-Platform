import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../core/bidi.dart';
import '../../core/formats.dart';
import '../../data/models/courier.dart';
import '../../data/models/customer.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_avatar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_icon_avatar.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/labels/event_labels.dart';
import '../../ui/style/status_style.dart';
import 'order_actions.dart';

TextStyle _tabular(TextStyle style) => style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

/// The six steps from « À valider » to « Payée » (`steps`): the bars up to the current one are filled; an order off the
/// normal path (unreachable, postponed…) fills as many as its card does, in the colour of its status, with its note.
class OrderProgress extends StatelessWidget {
  const OrderProgress({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final tone = orderStatusTone(c, order.status);
    final current = order.status.pathIndex;
    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 4,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, step) in OrderStatus.path.indexed)
                Expanded(
                  child: Column(
                    spacing: 6,
                    children: [
                      Container(
                        height: 4,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          color: current >= 0 && current >= i ? c.brandPrimary : (current < 0 && i < order.status.rail ? tone.fg : c.border),
                        ),
                      ),
                      _StepLabel(
                        step.label(l),
                        style: CodText.caption.copyWith(color: current == i ? c.text : c.textMuted, fontWeight: current == i ? FontWeight.w700 : FontWeight.w500),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (current < 0) ...[
            const SizedBox(height: CodSpace.space3),
            Row(
              spacing: CodSpace.space2,
              children: [
                CodIcon(orderStatusIcon(order.status), size: CodSize.iconSm, color: tone.fg),
                Expanded(
                  child: Text(order.note.isEmpty ? order.status.label(l) : order.note, style: CodText.bodySm.copyWith(color: tone.fg)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The name of a step under its bar. The cells are equal, and a label wider than its cell does not shrink: it spills
/// over its neighbours on both sides, and wraps at a space only when it is wider than its longest word (`fit-content`).
class _StepLabel extends StatelessWidget {
  const _StepLabel(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    TextPainter measure(String text, [double width = double.infinity]) =>
        TextPainter(text: TextSpan(text: text, style: style), textDirection: direction, textAlign: TextAlign.center)..layout(maxWidth: width);
    return LayoutBuilder(
      builder: (context, constraints) {
        final widest = measure(text).width;
        final longestWord = text.split(' ').map((word) => measure(word).width).fold(0.0, math.max);
        final width = math.max(longestWord, math.min(widest, constraints.maxWidth));
        final height = measure(text, width).height;
        return SizedBox(
          width: constraints.maxWidth,
          height: height,
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minWidth: width,
            maxWidth: width,
            minHeight: height,
            maxHeight: height,
            child: Text(text, textAlign: TextAlign.center, style: style),
          ),
        );
      },
    );
  }
}

/// Who ordered, where it goes, and what the customer already ordered (`Conversation`, address and history tags).
class OrderCustomerCard extends ConsumerWidget {
  const OrderCustomerCard({super.key, required this.order, required this.customer, required this.history, required this.conversationId});

  final Order order;
  final Customer customer;

  /// `2e commande · 1 livrée` or `Première commande`.
  final String history;
  final String? conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final ad = ref.watch(adsByIdProvider)[order.adId];
    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          Row(
            spacing: CodSpace.space3,
            children: [
              CodAvatar(initials: customer.initials, tone: avatarTone(customer.avatarHue)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customer.name, style: CodText.label.copyWith(color: c.text)),
                    Text(context.ltr(l.orderPhoneValid(customer.phone)), style: _tabular(CodText.caption.copyWith(color: c.textMuted))),
                  ],
                ),
              ),
              CodButton(
                label: l.orderOpenConversation,
                icon: CodIcons.conversation,
                variant: CodButtonVariant.outline,
                size: CodButtonSize.small,
                onPressed: conversationId == null ? null : () => context.openConversation(conversationId!),
              ),
            ],
          ),
          Row(
            spacing: CodSpace.space2,
            children: [
              CodIcon(CodIcons.city, size: CodSize.iconSm, color: c.textMuted),
              Expanded(
                child: Text(l.orderAddressLine(order.address ?? l.orderAddressSent, customer.city), style: CodText.bodySm.copyWith(color: c.text)),
              ),
            ],
          ),
          Wrap(
            spacing: CodSpace.space2,
            runSpacing: CodSpace.space2,
            children: [
              CodTag(label: history),
              if (ad != null) CodTag(label: l.orderFromAd(ad.name), tone: CodTagTone.whatsapp),
            ],
          ),
        ],
      ),
    );
  }
}

/// « Récapitulatif »: the jewels, the delivery, the total to collect and the parcel opening.
class OrderRecapCard extends ConsumerWidget {
  const OrderRecapCard({super.key, required this.order, required this.city, required this.delay});

  final Order order;
  final String city;

  /// `24 h`
  final String delay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final products = ref.watch(productsByIdProvider);
    final price = _tabular(CodText.body.copyWith(fontWeight: FontWeight.w600, color: c.text));
    final smallPrice = _tabular(CodText.bodySm.copyWith(fontWeight: FontWeight.w600, color: c.text));
    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          Text(l.orderRecapSection, style: CodText.label.copyWith(color: c.text)),
          for (final item in order.items) _Item(item: item, product: products[item.productId], price: price),
          Row(
            spacing: CodSpace.space3,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text(l.orderDeliveryLine(city, delay), style: CodText.bodySm.copyWith(color: c.textMuted))),
              Text(context.ltr(order.fee > 0 ? dh(order.fee) : l.orderFeeFree), style: smallPrice),
            ],
          ),
          if (order.fee == 0)
            Row(
              spacing: CodSpace.space3,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: Text(l.orderOfferLine, style: CodText.bodySm.copyWith(color: c.accentInk))),
                Text(context.ltr(l.orderOfferApplied), style: smallPrice.copyWith(color: c.accentInk)),
              ],
            ),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
            child: Row(
              spacing: CodSpace.space3,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: Text(l.orderTotal, style: CodText.label.copyWith(color: c.text))),
                Text(context.ltr(dh(order.total)), style: price.copyWith(fontSize: 22, height: 28 / 22)),
              ],
            ),
          ),
          Row(
            spacing: CodSpace.space2,
            children: [
              CodIcon(CodIcons.box, size: CodSize.iconSm, color: c.ai),
              Expanded(child: Text(l.orderParcelOpening, style: CodText.caption.copyWith(color: c.ai))),
            ],
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item, required this.product, required this.price});

  final OrderItem item;
  final Product? product;
  final TextStyle price;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final variant = item.metal.label(l) + (item.size == null ? '' : ' · ${item.size}');
    return Row(
      spacing: CodSpace.space3,
      children: [
        CodPhoto(category: product?.category ?? ProductCategory.ring, metal: item.metal),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product?.name ?? '', style: CodText.label.copyWith(color: c.text)),
              Text(l.orderItemVariant(variant, item.quantity), style: CodText.caption.copyWith(color: c.textMuted)),
            ],
          ),
        ),
        Text(context.ltr(dh((product?.price ?? 0) * item.quantity)), style: price),
      ],
    );
  }
}

/// « Livreur »: one choice per courier, the one in charge ticked.
class OrderCourierCard extends ConsumerWidget {
  const OrderCourierCard({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final couriers = ref.watch(couriersProvider).value ?? const <Courier>[];
    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          Text(l.orderCourierSection, style: CodText.label.copyWith(color: c.text)),
          for (final courier in couriers)
            _CourierChoice(
              courier: courier,
              selected: courier.id == order.courierId,
              onTap: () => assignCourierTo(context, ref, order, courier),
            ),
        ],
      ),
    );
  }
}

class _CourierChoice extends StatelessWidget {
  const _CourierChoice({required this.courier, required this.selected, required this.onTap});

  final Courier courier;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final radius = BorderRadius.circular(CodSpace.radiusLg - 4);
    return CodPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: courier.name,
      borderRadius: radius,
      scaleOnPress: false,
      builder: (context, state) => Container(
        constraints: const BoxConstraints(minHeight: CodSize.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? c.brandPrimarySoft : (state.hovered ? c.surfaceHover : null),
          border: Border.all(color: selected ? c.brandPrimary : c.border),
          borderRadius: radius,
        ),
        child: Row(
          spacing: CodSpace.space3,
          children: [
            CodIcon(CodIcons.truck, color: c.text),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(courier.name, style: CodText.label.copyWith(color: c.text)),
                  Text(
                    l.orderCourierSub(courier.contact, courier.cities.take(3).join(', ')),
                    style: CodText.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            if (selected) CodIcon(CodIcons.check, color: c.brandPrimary),
          ],
        ),
      ),
    );
  }
}

/// What the conversation of this order cost: the AI and WhatsApp.
class OrderCostCard extends StatelessWidget {
  const OrderCostCard({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final cost = order.aiCost;
    // A conversation that came from an ad is free on WhatsApp.
    final detail = order.adId != null ? l.orderCostSubAd(dh2(cost), dh2(0)) : l.orderCostSub(dh2(cost * 0.3), dh2(cost * 0.7));
    return CodCard(
      child: Row(
        spacing: CodSpace.space3,
        children: [
          CodIcon(CodIcons.coin, color: c.textMuted),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.orderCostTitle(dh2(cost)), style: CodText.label.copyWith(color: c.text)),
                Text(detail, style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// « Historique »: every step of the order, the latest first, with who did it.
class OrderHistoryCard extends ConsumerWidget {
  const OrderHistoryCard({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final couriers = ref.watch(couriersByIdProvider);
    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          Text(l.orderHistorySection, style: CodText.label.copyWith(color: c.text)),
          for (final event in order.events.reversed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: CodSpace.space3,
              children: [
                _who(l, c, event.actor),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(orderEventText(l, event, couriers), style: CodText.bodySm.copyWith(color: c.text)),
                      Text(
                        l.orderEventWhen(_whoLabel(l, event.actor), eventTime(event.at)),
                        style: CodText.caption.copyWith(color: c.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  static String _whoLabel(AppLocalizations l, OrderActor actor) => switch (actor) {
    OrderActor.ai => l.orderWhoAi,
    OrderActor.seller => l.orderWhoSeller,
    OrderActor.courier => l.orderWhoCourier,
    OrderActor.customer => l.orderWhoCustomer,
  };

  static Widget _who(AppLocalizations l, CodColors c, OrderActor actor) {
    final (icon, fg, bg) = switch (actor) {
      OrderActor.ai => (CodIcons.ai, c.ai, c.aiSoft),
      OrderActor.seller => (CodIcons.user, c.brandPrimary, c.brandPrimarySoft),
      OrderActor.courier => (CodIcons.truck, c.statusShipped, c.statusShippedSoft),
      OrderActor.customer => (CodIcons.conversation, c.textMuted, c.surfaceSunken),
    };
    return CodIconAvatar(icon: icon, fg: fg, bg: bg, size: 28);
  }
}

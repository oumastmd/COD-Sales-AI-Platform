import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/bidi.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_highlight.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/components/cod_pill.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/labels/time_labels.dart';
import '../../ui/style/status_style.dart';
import 'order_actions.dart';
import 'orders_state.dart';

/// Box of an order card (`ocard`): border, 12 px radius, level-1 shadow and level 2 under the pointer.
class OrderBox extends StatelessWidget {
  const OrderBox({super.key, required this.onTap, required this.semanticLabel, required this.padding, required this.child});

  final VoidCallback onTap;
  final String semanticLabel;
  final double padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final radius = BorderRadius.circular(12);
    return CodPressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      borderRadius: radius,
      scaleOnPress: false,
      builder: (context, state) => AnimatedContainer(
        duration: CodMotion.of(context, CodMotion.durationFast),
        width: double.infinity,
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: radius,
          border: Border.all(color: c.border),
          boxShadow: state.hovered ? CodShadows.level2(context.brightness) : CodShadows.level1(context.brightness),
        ),
        child: ExcludeSemantics(child: child),
      ),
    );
  }
}

/// The jewels of an order as small drawings (`thumbs`).
class OrderThumbs extends ConsumerWidget {
  const OrderThumbs({super.key, required this.items, required this.size, required this.artSize, required this.radius, required this.gap});

  final List<OrderItem> items;
  final double size;
  final double artSize;
  final double radius;
  final double gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsByIdProvider);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) SizedBox(width: gap),
            CodPhoto(
              category: products[item.productId]?.category ?? ProductCategory.ring,
              metal: item.metal,
              width: size,
              height: size,
              artSize: artSize,
              radius: radius,
            ),
          ],
        ],
      ),
    );
  }
}

String _itemsText(Order order, Map<String, Product> products) => order.items.map((item) => products[item.productId]?.name ?? '').join(' + ');

/// Order card of the mobile list (`ocard`), with the button that moves it to the next status below.
class OrderCard extends ConsumerWidget {
  const OrderCard({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final customer = ref.watch(customersByIdProvider)[order.customerId];
    final products = ref.watch(productsByIdProvider);
    final now = ref.watch(clockProvider);
    if (customer == null) return const SizedBox.shrink();
    final tone = orderStatusTone(c, order.status);
    final stuck = isStuckOrder(order, now);
    // Validation has its own screen: the card offers « Passer à … » for every other status that has a next one.
    final next = order.status == OrderStatus.toValidate ? null : order.status.next;
    final muted = CodText.caption.copyWith(color: c.textMuted);
    final status = order.status.label(l);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodHighlight(
          active: ref.watch(highlightedOrderProvider) == order.id,
          radius: 12,
          child: OrderBox(
            onTap: () => context.openScreen(AppScreen.order, order.id),
            semanticLabel: '#${order.id}, ${customer.shortName}, $status, ${dh(order.total)}, ${customer.city}',
            padding: CodSpace.space3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(context.ltr('#${order.id}'), style: muted.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                    const SizedBox(width: CodSpace.space2),
                    CodPill(label: status, fg: tone.fg, bg: tone.bg, icon: orderStatusIcon(order.status), height: 22, iconSize: 12),
                    const SizedBox(width: CodSpace.space2),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(timeAgo(l, order.createdAt, now), maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: CodSpace.space2),
                Row(
                  children: [
                    Expanded(
                      child: Text(customer.shortName, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.label.copyWith(color: c.text)),
                    ),
                    const SizedBox(width: CodSpace.space2),
                    Text(context.ltr(dh(order.total)), style: CodText.price.copyWith(color: c.text)),
                  ],
                ),
                const SizedBox(height: CodSpace.space2),
                Row(
                  children: [
                    OrderThumbs(items: order.items, size: 32, artSize: 24, radius: 8, gap: CodSpace.space2),
                    const SizedBox(width: CodSpace.space2),
                    Expanded(
                      child: Text(
                        _itemsText(order, products),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CodText.bodySm.copyWith(color: c.textMuted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: CodSpace.space2),
                Row(
                  children: [
                    CodIcon(CodIcons.city, size: CodSize.iconSm, color: c.textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(customer.city, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.bodySm.copyWith(color: c.textMuted)),
                    ),
                    if (order.adId != null) ...[const SizedBox(width: 6), CodTag(label: l.orderAdTag, tone: CodTagTone.whatsapp)],
                    // At its natural width unless the row is very narrow: the city shortens first (`grow ell`).
                    if (stuck) ...[
                      const SizedBox(width: 6),
                      ConstrainedBox(constraints: const BoxConstraints(maxWidth: 190), child: CodTag(label: stuckLabel(l, order, now), tone: CodTagTone.danger)),
                    ],
                  ],
                ),
                const SizedBox(height: CodSpace.space2),
                _Rail(filled: order.status.rail, color: tone.fg),
              ],
            ),
          ),
        ),
        if (next != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: CodButton(
              label: l.orderNext(next.label(l)),
              trailingIcon: CodIcons.chevronRight,
              size: CodButtonSize.small,
              variant: CodButtonVariant.ghost,
              onPressed: () => changeOrderStatus(context, ref, order.id, next),
            ),
          ),
        ],
      ],
    );
  }
}

/// The 6-segment progress rail of a card (`rail`): the first [filled] segments in the colour of the status.
class _Rail extends StatelessWidget {
  const _Rail({required this.filled, required this.color});

  final int filled;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < 6; i++) ...[
        if (i > 0) const SizedBox(width: 3),
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(color: i < filled ? color : context.cod.border, borderRadius: BorderRadius.circular(2)),
          ),
        ),
      ],
    ],
  );
}

/// Order card of a board column (`ocard kc`): compact, with the status pill when the column holds several.
class OrderBoardCard extends ConsumerWidget {
  const OrderBoardCard({super.key, required this.order, required this.showStatus});

  final Order order;
  final bool showStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final customer = ref.watch(customersByIdProvider)[order.customerId];
    final now = ref.watch(clockProvider);
    if (customer == null) return const SizedBox.shrink();
    final tone = orderStatusTone(c, order.status);
    final stuck = isStuckOrder(order, now);
    final muted = CodText.caption.copyWith(color: c.textMuted);
    final status = order.status.label(l);

    return CodHighlight(
      active: ref.watch(highlightedOrderProvider) == order.id,
      radius: 12,
      child: OrderBox(
        onTap: () => context.openScreen(AppScreen.order, order.id),
        semanticLabel: '#${order.id}, ${customer.shortName}, $status, ${dh(order.total)}, ${customer.city}',
        padding: CodSpace.space3,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(context.ltr('#${order.id}'), style: muted.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                const SizedBox(width: 6),
                Flexible(child: Text(elapsedShort(l, order.createdAt, now), maxLines: 1, overflow: TextOverflow.ellipsis, style: muted)),
              ],
            ),
            const SizedBox(height: CodSpace.space2),
            Text(customer.shortName, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.label.copyWith(color: c.text)),
            const SizedBox(height: CodSpace.space2),
            Row(
              children: [
                OrderThumbs(items: order.items, size: 22, artSize: 17, radius: 6, gap: 6),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.ltr(dh(order.total)),
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CodText.price.copyWith(color: c.text, fontSize: 13, height: 18 / 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: CodSpace.space2),
            Text(customer.city, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
            if (showStatus) ...[
              const SizedBox(height: CodSpace.space2),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: CodPill(label: status, fg: tone.fg, bg: tone.bg, icon: orderStatusIcon(order.status), height: 20, iconSize: 12, fontSize: 11),
              ),
            ],
            if (stuck) ...[
              const SizedBox(height: CodSpace.space2),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: CodTag(label: stuckLabel(l, order, now), tone: CodTagTone.danger),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

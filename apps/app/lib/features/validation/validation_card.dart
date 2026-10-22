import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bidi.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../data/models/city.dart';
import '../../data/models/customer.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/labels/time_labels.dart';
import '../../ui/style/status_style.dart';

/// The order being validated (`OrderSummary` + checks): customer, items, what the control verified, address.
class ValidationCard extends ConsumerWidget {
  const ValidationCard({super.key, required this.order, required this.onOpenConversation});

  final Order order;
  final VoidCallback? onOpenConversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final customer = ref.watch(customersByIdProvider)[order.customerId];
    final cities = ref.watch(citiesProvider).value ?? const <City>[];
    final products = ref.watch(productsByIdProvider);
    final orders = ref.watch(ordersProvider).value ?? const <Order>[];
    if (customer == null) return const SizedBox.shrink();
    final city = cities.where((x) => x.name == customer.city).firstOrNull;
    final others = orders.where((o) => o.customerId == customer.id && o.id != order.id);
    final inProgress = others.any((o) => const [OrderStatus.newOrder, OrderStatus.toValidate, OrderStatus.confirmed].contains(o.status));
    final checks = <({String text, CodIcons icon, Color color})>[
      (text: l.validationCheckPhone(customer.phone), icon: CodIcons.check, color: c.success),
      city != null
          ? (
              text: l.validationCheckCity(
                customer.city,
                order.fee == 0 ? l.validationFreeShipping : dh(order.fee),
                deliveryLabel(city.deliveryHours),
              ),
              icon: CodIcons.check,
              color: c.success,
            )
          : (text: l.validationCheckCityMissing, icon: CodIcons.alert, color: c.warning),
      (text: l.validationCheckStock, icon: CodIcons.check, color: c.success),
      (text: l.validationCheckRecap, icon: CodIcons.check, color: c.success),
      if (inProgress) (text: l.validationCheckOther, icon: CodIcons.alert, color: c.warning),
      if (others.isEmpty) (text: l.validationCheckFirst, icon: CodIcons.user, color: c.info),
    ];

    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.ltr(l.validationConfirmedBy(order.id, timeAgo(l, order.createdAt, ref.watch(clockProvider)))),
            style: CodText.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          const SizedBox(height: CodSpace.space4),
          _Who(customer: customer, total: order.total),
          const SizedBox(height: CodSpace.space4),
          for (final (i, item) in order.items.indexed) ...[
            if (i > 0) const SizedBox(height: CodSpace.space2),
            _Item(item: item, product: products[item.productId]),
          ],
          const SizedBox(height: CodSpace.space4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: 10),
            decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                for (final (i, check) in checks.indexed) ...[
                  if (i > 0) const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: CodIcon(check.icon, size: CodSize.iconSm, color: check.color),
                      ),
                      const SizedBox(width: CodSpace.space2),
                      Expanded(
                        child: Text(check.text, style: CodText.bodySm.copyWith(color: c.text)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: CodSpace.space4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: CodIcon(CodIcons.city, size: CodSize.iconSm, color: c.textMuted),
              ),
              const SizedBox(width: CodSpace.space2),
              Expanded(
                child: Text(
                  l.validationAddress(order.address ?? l.validationAddressDefault, customer.city),
                  style: CodText.bodySm.copyWith(color: c.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: CodSpace.space4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: CodButton(
              label: l.validationReread,
              size: CodButtonSize.small,
              variant: CodButtonVariant.ghost,
              horizontalPadding: 0,
              onPressed: onOpenConversation,
            ),
          ),
        ],
      ),
    );
  }
}

class _Who extends StatelessWidget {
  const _Who({required this.customer, required this.total});

  final Customer customer;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: avatarColors(c, customer.avatarHue).bg, shape: BoxShape.circle),
          child: Center(
            child: Text(customer.initials, style: CodText.label.copyWith(color: avatarColors(c, customer.avatarHue).fg, height: 1)),
          ),
        ),
        const SizedBox(width: CodSpace.space3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                customer.name,
                style: CodText.subheading.copyWith(color: c.text, height: 22 / 16),
              ),
              Text(customer.city, style: CodText.bodySm.copyWith(color: c.textMuted)),
            ],
          ),
        ),
        Text(
          context.ltr(dh(total)),
          style: CodText.priceLg.copyWith(color: c.text, height: 28 / 22),
        ),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item, required this.product});

  final OrderItem item;
  final Product? product;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final variant = '${item.metal.label(l)}${item.size == null ? '' : ' · ${item.size}'}';
    return Row(
      children: [
        CodPhoto(category: product?.category ?? ProductCategory.ring, metal: item.metal, width: 44, height: 44, artSize: 32),
        const SizedBox(width: CodSpace.space3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product?.name ?? '', style: CodText.label.copyWith(color: c.text)),
              Text(variant, style: CodText.caption.copyWith(color: c.textMuted)),
            ],
          ),
        ),
        Text(
          context.ltr(dh((product?.price ?? 0) * item.quantity)),
          style: CodText.price.copyWith(color: c.text, fontSize: 13, height: 18 / 13),
        ),
      ],
    );
  }
}

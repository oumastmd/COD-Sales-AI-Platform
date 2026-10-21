import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/formats.dart';
import '../../data/models/ad.dart';
import '../../data/models/conversation.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/style/status_style.dart';

/// Above the messages: the ad the customer came from (`AdCard`), what the conversation cost (`CostTicket`),
/// its language, and the order it led to.
class ConversationContext extends ConsumerWidget {
  const ConversationContext({super.key, required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ad = ref.watch(adsByIdProvider)[conversation.adId];
    final product = ref.watch(productsByIdProvider)[ad?.productId];
    final order = ref.watch(ordersProvider).value?.where((o) => o.id == conversation.orderId).firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CodSpace.space4, CodSpace.space3, CodSpace.space4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ad != null && product != null) ...[_AdCard(ad: ad, product: product), const SizedBox(height: CodSpace.space2)],
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _CostTicket(conversation: conversation),
              CodTag(label: conversation.language.label(l)),
              if (order != null) _OrderTag(order: order),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdCard extends StatelessWidget {
  const _AdCard({required this.ad, required this.product});

  final Ad ad;
  final Product product;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: 10),
      decoration: BoxDecoration(color: c.whatsappSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          CodPhoto(category: product.category, metal: ad.metal, background: c.surface),
          const SizedBox(width: CodSpace.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CodOverline(l.convAdArrival, color: c.whatsappInk),
                Text(
                  l.convAdTitle(ad.name, ad.networkLabel(l), ad.formatLabel(l)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CodText.label.copyWith(color: c.text),
                ),
                Text(l.convAdProduct(product.name, dayMonth(ad.date)), style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// « Gratuit jusqu’au 25/10 · 0,00 DH » or « Coût : 0,21 DH » (`CostTicket`).
class _CostTicket extends StatelessWidget {
  const _CostTicket({required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final free = conversation.freeUntil;
    return CodTag(
      label: free != null ? l.convCostFree(dayMonth(free), dh2(0)) : l.convCost(dh2(conversation.cost)),
      tone: free != null ? CodTagTone.whatsapp : CodTagTone.neutral,
      icon: CodIcons.coin,
    );
  }
}

class _OrderTag extends StatelessWidget {
  const _OrderTag({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final tone = orderStatusTone(c, order.status);
    final label = l.convOrderTagTotal(order.id, order.status.label(l), dh(order.total));
    return CodPressable(
      onTap: () => context.openScreen(AppScreen.order, order.id),
      borderRadius: BorderRadius.circular(CodSpace.radiusSm),
      semanticLabel: label,
      scaleOnPress: false,
      builder: (context, state) => ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 28),
          padding: const EdgeInsets.symmetric(horizontal: CodSpace.space2),
          decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(CodSpace.radiusSm)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CodIcon(orderStatusIcon(order.status), size: 12, color: tone.fg),
              const SizedBox(width: CodSpace.space1),
              Text(label, style: CodText.labelSm.copyWith(letterSpacing: 0, color: tone.fg)),
            ],
          ),
        ),
      ),
    );
  }
}

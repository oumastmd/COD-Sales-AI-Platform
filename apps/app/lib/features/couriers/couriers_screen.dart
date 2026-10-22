import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bidi.dart';
import '../../data/models/courier.dart';
import '../../data/models/order.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_icon_avatar.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_switch.dart';
import 'courier_sheet.dart';
import 'couriers_state.dart';
import 'export_card.dart';

/// « Livreurs et export »: the couriers who carry the parcels, and the file of confirmed orders to hand them
/// until the courier's own system is connected.
class CouriersScreen extends ConsumerWidget {
  const CouriersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final couriers = ref.watch(couriersProvider).value ?? const <Courier>[];
    final orders = ref.watch(ordersProvider).value ?? const <Order>[];
    final desktop = context.isDesktop;

    final left = <Widget>[
      CodSectionHeader(
        title: l.couriersSection,
        top: 4,
        trailing: CodButton(
          label: l.couriersAdd,
          icon: CodIcons.plus,
          variant: CodButtonVariant.ghost,
          size: CodButtonSize.small,
          onPressed: () => showCourierSheet(context),
        ),
      ),
      const SizedBox(height: CodSpace.space3),
      for (final (i, courier) in couriers.indexed) ...[
        if (i > 0) const SizedBox(height: CodSpace.space3),
        _CourierCard(courier: courier, parcels: parcelsInProgress(orders, courier.id)),
      ],
    ];
    final right = <Widget>[
      CodSectionHeader(
        title: l.exportSection,
        top: 4,
        trailing: Text(l.exportHint, style: CodText.caption.copyWith(color: c.textMuted)),
      ),
      const SizedBox(height: CodSpace.space3),
      ExportCard(ready: confirmedOrders(orders)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(title: l.navCouriers),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: desktop ? 880 : double.infinity),
              // `hgrid`: two columns at 1.5 to 1 on a wide window; on a narrow one they follow each other with no space between.
              child: desktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 28,
                      children: [
                        Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: left)),
                        Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: right)),
                      ],
                    )
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...left, ...right]),
            ),
          ),
        ),
      ],
    );
  }
}

/// A courier: who to call, whether available, the cities served and the parcels carried now.
class _CourierCard extends ConsumerWidget {
  const _CourierCard({required this.courier, required this.parcels});

  final Courier courier;
  final int parcels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          Row(
            spacing: CodSpace.space3,
            children: [
              CodIconAvatar(icon: CodIcons.truck, fg: c.brandPrimary, bg: c.brandPrimarySoft, size: CodSize.avatarMd, iconSize: CodSize.iconMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(courier.name, style: CodText.label.copyWith(color: c.text)),
                    Text(
                      context.ltr('${courier.contact} · ${courier.phone}'),
                      style: CodText.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ],
                ),
              ),
              CodSwitch(
                value: courier.active,
                semanticLabel: l.couriersAvailable(courier.name),
                onChanged: (active) => ref.read(courierRepositoryProvider).setActive(courier.id, active),
              ),
            ],
          ),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final city in courier.cities) CodTag(label: city)]),
          Row(
            spacing: CodSpace.space2,
            children: [
              CodIcon(CodIcons.box, size: CodSize.iconSm, color: c.textMuted),
              Expanded(child: Text(l.couriersLoad(parcels), style: CodText.bodySm.copyWith(color: c.textMuted))),
            ],
          ),
        ],
      ),
    );
  }
}

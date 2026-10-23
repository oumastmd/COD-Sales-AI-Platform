import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/formats.dart';
import '../../data/models/order.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_pressable.dart';
import 'new_order_sheet.dart';
import 'orders_board.dart';
import 'orders_list.dart';
import 'orders_tabs.dart';

/// « Commandes »: the tabs and the card list on mobile, the board with its 7 columns on desktop.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final toValidate = [
      for (final order in ref.watch(ordersProvider).value ?? const <Order>[])
        if (order.status == OrderStatus.toValidate) order,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navOrders,
          showBack: false,
          actions: [
            CodButton(label: l.ordersNew, icon: CodIcons.plus, size: CodButtonSize.small, onPressed: () => showNewOrderSheet(context)),
            CodButton(
              label: l.ordersExport,
              icon: CodIcons.download,
              size: CodButtonSize.small,
              variant: CodButtonVariant.outline,
              onPressed: () => context.openScreen(AppScreen.couriers),
            ),
          ],
        ),
        if (toValidate.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(CodSpace.space4, 0, CodSpace.space4, 6),
            child: _ValidationBanner(count: toValidate.length, total: toValidate.fold(0, (sum, order) => sum + order.total)),
          ),
        const OrderTabs(),
        Expanded(child: context.isDesktop ? const OrdersBoard() : const OrdersList()),
      ],
    );
  }
}

/// « 3 commandes à valider » (`ordcta`): leads to the validation screen.
class _ValidationBanner extends StatelessWidget {
  const _ValidationBanner({required this.count, required this.total});

  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final title = l.ordersToValidateTitle(count);
    final sub = l.ordersToValidateSub(dh(total));
    final radius = BorderRadius.circular(CodSpace.radiusLg);
    return CodPressable(
      onTap: () => context.openScreen(AppScreen.validation),
      semanticLabel: '$title. $sub',
      borderRadius: radius,
      scaleOnPress: false,
      builder: (context, state) => Container(
        constraints: const BoxConstraints(minHeight: CodSize.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: 14),
        // `.tile` keeps its 1 px border (transparent here): 74 px high in all.
        decoration: BoxDecoration(color: c.statusToValidateSoft, borderRadius: radius, border: Border.all(color: Colors.transparent)),
        child: ExcludeSemantics(
          child: Row(
            children: [
              CodIcon(CodIcons.clock, size: CodSize.iconLg, color: c.statusToValidate),
              const SizedBox(width: CodSpace.space1),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: CodText.label.copyWith(color: c.text)),
                    Text(sub, style: CodText.caption.copyWith(color: c.textMuted)),
                  ],
                ),
              ),
              const SizedBox(width: CodSpace.space1),
              Container(
                height: CodSize.controlH,
                padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: state.hovered ? c.brandPrimaryHover : c.brandPrimary,
                  borderRadius: BorderRadius.circular(CodSpace.radiusMd),
                ),
                child: Text(l.ordersToValidateAction, style: CodText.label.copyWith(fontSize: 13, color: c.onBrandPrimary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

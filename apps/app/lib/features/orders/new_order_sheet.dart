import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../core/formats.dart';
import '../../data/models/activity.dart';
import '../../data/models/city.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../data/providers.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';
import '../../ui/labels/enum_labels.dart';
import 'orders_state.dart';

/// « Nouvelle commande »: an order taken by phone or in the shop, created « Confirmée ».
Future<void> showNewOrderSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  return showCodSheet<void>(context, title: l.newOrderTitle, builder: (_) => NewOrderForm(screenContext: context));
}

/// 12 px between fields, of which the last row's 4 px of touch area.
const _afterChips = 8.0;

class NewOrderForm extends ConsumerStatefulWidget {
  const NewOrderForm({super.key, required this.screenContext});

  /// The screen that opened the sheet: the « Ouvrir » action of the toast navigates from it.
  final BuildContext screenContext;

  @override
  ConsumerState<NewOrderForm> createState() => _NewOrderFormState();
}

class _NewOrderFormState extends ConsumerState<NewOrderForm> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String _city = 'Agadir';
  String _productId = 'p1';
  Metal _metal = Metal.gold;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(codToastProvider.notifier);
    final name = _name.text.trim();
    if (name.isEmpty) {
      toast.show(CodToastData(l.toastOrderNameMissing));
      return;
    }
    final phone = normalizeMoroccanPhone(_phone.text);
    if (phone == null) {
      toast.show(CodToastData(l.toastOrderPhoneInvalid));
      return;
    }
    final order = await ref
        .read(orderRepositoryProvider)
        .createManualOrder(ManualOrder(customerName: name, phone: phone, city: _city, productId: _productId, metal: _metal));
    ref.read(orderTabProvider.notifier).set(const OrderTab.of(OrderStatus.confirmed));
    ref.read(highlightedOrderProvider.notifier).set(order.id);
    if (mounted) Navigator.of(context).pop();
    final screen = widget.screenContext;
    toast.show(
      CodToastData(
        l.toastOrderCreated(order.id, dh(order.total)),
        actionLabel: l.actionOpen,
        onAction: () {
          if (screen.mounted) followTarget(screen, OrderTarget(order.id));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final allCities = ref.watch(citiesProvider).value ?? const <City>[];
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    if (products.isEmpty) return const SizedBox.shrink();
    final product = products.where((p) => p.id == _productId).firstOrNull ?? products.first;
    final fee = allCities.where((city) => city.name == _city).firstOrNull?.fee ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CodTextField(label: l.newOrderCustomer, placeholder: l.newOrderCustomerPlaceholder, controller: _name),
            ),
            const SizedBox(width: CodSpace.space3),
            Expanded(
              child: CodTextField(
                label: l.newOrderPhone,
                placeholder: l.newOrderPhonePlaceholder,
                controller: _phone,
                keyboardType: TextInputType.phone,
              ),
            ),
          ],
        ),
        const SizedBox(height: CodSpace.space3),
        _ChoiceField(
          label: l.newOrderCity,
          chips: [
            for (final city in allCities.where((city) => city.served))
              CodChip(label: city.name, selected: city.name == _city, onTap: () => setState(() => _city = city.name)),
          ],
        ),
        const SizedBox(height: _afterChips),
        _ChoiceField(
          label: l.newOrderJewel,
          chips: [
            for (final p in products)
              CodChip(
                label: p.name,
                selected: p.id == product.id,
                onTap: () => setState(() {
                  _productId = p.id;
                  _metal = p.metals.first;
                }),
              ),
          ],
        ),
        const SizedBox(height: _afterChips),
        _ChoiceField(
          label: l.newOrderColor,
          chips: [
            for (final metal in product.metals)
              CodChip(label: metal.label(l), leading: CodMetalDot(metal), selected: metal == _metal, onTap: () => setState(() => _metal = metal)),
          ],
        ),
        const SizedBox(height: _afterChips),
        Container(
          padding: const EdgeInsets.all(CodSpace.space3),
          decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              Expanded(
                child: Text(l.newOrderSummary(product.name, _metal.label(l), _city), style: CodText.bodySm.copyWith(color: c.text)),
              ),
              const SizedBox(width: CodSpace.space2),
              Text(dh(product.price + fee), style: CodText.price.copyWith(color: c.text)),
            ],
          ),
        ),
        const SizedBox(height: CodSpace.space3),
        Text(l.newOrderHint, style: CodText.caption.copyWith(color: c.textMuted)),
        const SizedBox(height: CodSpace.space3),
        CodButton(label: l.newOrderCreate, size: CodButtonSize.large, onPressed: _create),
      ],
    );
  }
}

/// A label over a row of choice chips (`field` + `row g6 wrapr`).
class _ChoiceField extends StatelessWidget {
  const _ChoiceField({required this.label, required this.chips});

  final String label;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: CodText.label.copyWith(color: context.cod.text)),
      // 6 px under the label, of which the first row's 4 px of touch area.
      const SizedBox(height: 2),
      CodChipWrap(children: chips),
    ],
  );
}

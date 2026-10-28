import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../core/bidi.dart';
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
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';
import 'orders_state.dart';

/// « Nouvelle commande »: an order taken by phone or in the shop, created « Confirmée ».
Future<void> showNewOrderSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  return showCodSheet<void>(context, title: l.newOrderTitle, builder: (_) => NewOrderForm(screenContext: context));
}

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
  // What the seller picked; null until she picks, then the first one of her own cities, products and variants is used.
  String? _pickedCity;
  String? _pickedProductId;
  String? _pickedVariantId;
  bool _saving = false;

  List<City> get _servedCities => [for (final city in ref.read(citiesProvider).value ?? const <City>[]) if (city.served) city];
  Product? get _product {
    final products = ref.read(productsProvider).value ?? const <Product>[];
    return products.where((p) => p.id == _pickedProductId).firstOrNull ?? products.firstOrNull;
  }

  String get _city {
    final served = _servedCities;
    return served.any((city) => city.name == _pickedCity) ? _pickedCity! : (served.firstOrNull?.name ?? '');
  }

  Variant? get _variant {
    final variants = _product?.variants ?? const <Variant>[];
    return variants.where((v) => v.id == _pickedVariantId).firstOrNull ?? variants.firstOrNull;
  }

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
    final variant = _variant;
    if (variant == null || _city.isEmpty) return;
    // One request at a time: a second tap would make a second order and close the screen behind the sheet.
    if (_saving) return;
    _saving = true;
    final Order order;
    try {
      order = await ref.read(orderRepositoryProvider).createManualOrder(ManualOrder(customerName: name, phone: phone, city: _city, variantId: variant.id));
    } on Object {
      _saving = false;
      rethrow;
    }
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
    final product = _product ?? products.first;
    final variant = product.variants.where((v) => v.id == _variant?.id).firstOrNull ?? product.variants.firstOrNull;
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
        CodChoiceField(
          label: l.newOrderCity,
          chips: [
            for (final city in allCities.where((city) => city.served))
              CodChip(label: city.name, selected: city.name == _city, onTap: () => setState(() => _pickedCity = city.name)),
          ],
        ),
        const SizedBox(height: CodChoiceField.gapAfter),
        CodChoiceField(
          label: l.newOrderProduct,
          chips: [
            for (final p in products)
              CodChip(
                label: p.name,
                selected: p.id == product.id,
                onTap: () => setState(() {
                  _pickedProductId = p.id;
                  _pickedVariantId = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: CodChoiceField.gapAfter),
        if (product.variants.length > 1) ...[
          CodChoiceField(
            label: l.newOrderVariant,
            chips: [
              for (final v in product.variants)
                CodChip(label: v.label, selected: v.id == variant?.id, onTap: () => setState(() => _pickedVariantId = v.id)),
            ],
          ),
          const SizedBox(height: CodChoiceField.gapAfter),
        ],
        Container(
          padding: const EdgeInsets.all(CodSpace.space3),
          decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              Expanded(
                child: Text(l.newOrderSummary([product.name, if (variant != null && variant.label.isNotEmpty) variant.label].join(' · '), _city), style: CodText.bodySm.copyWith(color: c.text)),
              ),
              const SizedBox(width: CodSpace.space2),
              Text(context.ltr(dh(product.price + fee)), style: CodText.price.copyWith(color: c.text)),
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

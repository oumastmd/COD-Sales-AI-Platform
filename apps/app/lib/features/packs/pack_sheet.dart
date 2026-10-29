import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formats.dart';
import '../../data/models/product.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';

/// « Créer une parure »: a name, the jewels inside (two at least) and a fixed price.
Future<void> showPackSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  return showCodSheet<void>(context, title: l.packSheetTitle, builder: (_) => const _PackForm());
}

class _PackForm extends ConsumerStatefulWidget {
  const _PackForm();

  @override
  ConsumerState<_PackForm> createState() => _PackFormState();
}

class _PackFormState extends ConsumerState<_PackForm> {
  final _name = TextEditingController();
  final _price = TextEditingController();

  /// In the order they were picked: the composition lists them that way.
  final _picked = <String>[];
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _create(List<Product> products) async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(codToastProvider.notifier);
    final price = int.tryParse(_price.text.trim()) ?? 0;
    if (_name.text.trim().isEmpty || _picked.length < 2 || price <= 0) {
      toast.show(CodToastData(l.toastPackInvalid));
      return;
    }
    // One request at a time: a second tap would make a second pack.
    if (_saving) return;
    _saving = true;
    try {
      await ref.read(catalogRepositoryProvider).createPack(name: _name.text, productIds: _picked, price: price);
    } on Object {
      _saving = false;
      return toast.show(CodToastData(l.saveFailed));
    }
    if (mounted) Navigator.of(context).pop();
    toast.show(CodToastData(l.toastPackCreated));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final products = [
      for (final product in ref.watch(productsProvider).value ?? const <Product>[])
        product,
    ];
    final byId = {for (final product in products) product.id: product};
    final sum = _picked.fold(0, (total, id) => total + (byId[id]?.price ?? 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodTextField(label: l.packName, placeholder: l.packNamePlaceholder, controller: _name),
        const SizedBox(height: CodSpace.space3),
        CodChoiceField(
          label: l.packItems,
          chips: [
            for (final product in products)
              CodChip(
                label: product.name,
                selected: _picked.contains(product.id),
                onTap: () => setState(() => _picked.contains(product.id) ? _picked.remove(product.id) : _picked.add(product.id)),
              ),
          ],
        ),
        // 6 px under the chips, of which the last row's 4 px of touch area.
        const SizedBox(height: 2),
        Text(
          _picked.isEmpty ? l.packItemsNone : l.packItemsSummary(_picked.length, dh(sum)),
          style: CodText.caption.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: CodSpace.space3),
        CodTextField(label: l.packPrice, controller: _price, suffix: l.unitDh, keyboardType: TextInputType.number),
        const SizedBox(height: CodSpace.space3),
        CodButton(label: l.packCreate, size: CodButtonSize.large, onPressed: () => _create(products)),
      ],
    );
  }
}

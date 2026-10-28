import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../core/bidi.dart';
import '../../data/models/product.dart';
import '../../data/providers.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';
import 'product_actions.dart';
import 'product_gallery.dart';
import 'variant_list.dart';

/// « Fiche produit »: its picture per variant, its name, category, price, description, other names and variants.
/// Every edit is saved at once, so the AI uses it right away; « Enregistrer » confirms.
class ProductScreen extends ConsumerStatefulWidget {
  const ProductScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends ConsumerState<ProductScreen> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _description = TextEditingController();
  final _newAlt = TextEditingController();
  String? _variantId;
  final _newValues = [TextEditingController(), TextEditingController()];
  /// The product the fields were filled from: just after « Créer », the list may not have the new product yet and the screen
  /// shows another one meanwhile; the fields follow when the right one arrives.
  String? _loadedId;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    _newAlt.dispose();
    for (final controller in _newValues) {
      controller.dispose();
    }
    super.dispose();
  }

  Product? _find(List<Product> products) => products.where((p) => p.id == widget.productId).firstOrNull ?? products.firstOrNull;

  /// What the seller typed and the list does not hold yet: the database answers a moment after each write, and the next edit
  /// builds on this, so a name then a price typed one after the other do not undo each other.
  Product? _typed;

  /// The writes go one after the other, in the order of the edits.
  Future<void> _writing = Future.value();

  /// Applies [edit] to the product as the seller left it and saves it. A blank name or a price that is not a positive number is
  /// not saved (the field keeps what is typed, the product keeps its last good value).
  void _edit(Product Function(Product product) edit) {
    // Only this product: while it is not in the list yet (just created), the screen shows another one and must not write to it.
    final listed = (ref.read(productsProvider).value ?? const <Product>[]).where((p) => p.id == widget.productId).firstOrNull;
    final base = _typed ?? listed;
    if (base == null) return;
    final next = edit(base);
    if (next.name.trim().isEmpty || next.price <= 0) return;
    _typed = next;
    final repository = ref.read(catalogRepositoryProvider);
    final toast = ref.read(codToastProvider.notifier);
    final failed = AppLocalizations.of(context).saveFailed;
    _writing = _writing.then((_) => repository.saveProduct(next)).catchError((Object _) {
      _typed = null;
      toast.show(CodToastData(failed));
    });
  }

  /// The list has what was typed: the next edit starts from the list again.
  void _forgetTypedWhenSaved(Product listed) {
    final typed = _typed;
    if (typed == null) return;
    final same = typed.name == listed.name && typed.categoryId == listed.categoryId && typed.price == listed.price && typed.description == listed.description && listEquals(typed.altNames, listed.altNames);
    if (same) _typed = null;
  }

  void _addAltName() {
    final name = _newAlt.text.trim();
    if (name.isEmpty) return;
    _edit((p) => p.altNames.any((alt) => alt.toLowerCase() == name.toLowerCase()) ? p : p.copyWith(altNames: [...p.altNames, name]));
    _newAlt.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final product = _find(ref.watch(productsProvider).value ?? const <Product>[]);
    if (product == null) return const SizedBox.shrink();
    _forgetTypedWhenSaved(product);
    if (_loadedId != product.id) {
      _name.text = product.name;
      _price.text = '${product.price}';
      _description.text = product.description;
      _loadedId = product.id;
    }
    final categories = [for (final c in ref.watch(categoriesProvider).value ?? const <Category>[]) if (c.active || c.id == product.categoryId) c];
    final variant = product.variants.where((v) => v.id == _variantId).firstOrNull ?? product.variants.firstOrNull;
    final desktop = context.isDesktop;

    final left = <Widget>[
      if (variant != null) ProductGallery(product: product, variant: variant, onPick: (v) => setState(() => _variantId = v.id)),
      const SizedBox(height: CodSpace.space3),
      Text(l.productPhotoNote, style: CodText.caption.copyWith(color: c.textMuted)),
      const SizedBox(height: CodSpace.space3),
      CodTextField(label: l.productName, controller: _name, maxLength: productNameMax, onChanged: (text) => _edit((p) => p.copyWith(name: text))),
      const SizedBox(height: CodSpace.space3),
      CodChoiceField(
        label: l.productCategory,
        chips: [
          for (final category in categories)
            CodChip(
              label: category.name,
              selected: product.categoryId == category.id,
              onTap: () => _edit((p) => p.copyWith(categoryId: category.id, categoryName: category.name)),
            ),
        ],
      ),
      const SizedBox(height: CodChoiceField.gapAfter),
      CodTextField(
        label: l.productPrice,
        controller: _price,
        suffix: l.unitDh,
        keyboardType: TextInputType.number,
        onChanged: (text) => _edit((p) => p.copyWith(price: int.tryParse(text.trim()) ?? 0)),
      ),
      const SizedBox(height: CodSpace.space3),
      CodTextField(label: l.productDescription, controller: _description, multiline: true, onChanged: (text) => _edit((p) => p.copyWith(description: text))),
    ];

    final right = <Widget>[
      _AltNames(product: product, controller: _newAlt, onAdd: _addAltName, onRemove: (name) => _edit((p) => p.copyWith(altNames: [...p.altNames]..remove(name)))),
      const SizedBox(height: CodSpace.space3),
      Text(l.productPoints, style: CodText.label.copyWith(color: c.text)),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [for (final point in product.points) CodTag(label: point, tone: CodTagTone.primary)],
      ),
      // `sech` with a top margin of 8 px between two blocks 12 px apart.
      const SizedBox(height: CodSpace.space3 + CodSpace.space2),
      Row(
        children: [
          Expanded(child: Text(l.productVariants, style: CodText.label.copyWith(color: c.text))),
          const SizedBox(width: CodSpace.space3),
          Text('${l.pieceCount(product.totalStock)} · ${l.variantCount(product.variants.length)}', style: CodText.caption.copyWith(color: c.textMuted)),
        ],
      ),
      const SizedBox(height: CodSpace.space3 + 10),
      VariantList(product: product),
      const SizedBox(height: CodSpace.space3),
      if (product.optionNames.isNotEmpty) ...[
        Text(l.productAddVariant, style: CodText.bodySm.copyWith(color: c.textMuted)),
        const SizedBox(height: CodSpace.space2),
        for (var i = 0; i < product.optionNames.length; i++) ...[
          CodTextField(label: product.optionNames[i], semanticLabel: l.productAddVariantValue(product.optionNames[i]), controller: _newValues[i], maxLength: optionValueMax),
          const SizedBox(height: CodSpace.space2),
        ],
        CodButton(label: l.productAddVariantButton, variant: CodButtonVariant.outline, onPressed: () => _addVariant(product)),
      ],
      if (product.missingPhotoCount > 0) ...[
        const SizedBox(height: CodSpace.space3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CodSpace.space2,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: CodIcon(CodIcons.alert, size: CodSize.iconSm, color: c.warning),
            ),
            Expanded(child: Text(l.productMissingWarning, style: CodText.bodySm.copyWith(color: c.warning))),
          ],
        ),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: product.name,
          leading: CodIconButton(icon: CodIcons.chevronLeft, semanticLabel: l.navBack, onPressed: context.goBack),
          actions: [
            CodButton(
              label: l.productSave,
              size: CodButtonSize.small,
              onPressed: () => ref.read(codToastProvider.notifier).show(CodToastData(l.toastProductSaved)),
            ),
          ],
        ),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: desktop ? 880 : double.infinity),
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

  Future<void> _addVariant(Product product) async {
    final l = AppLocalizations.of(context);
    final options = [for (var i = 0; i < product.optionNames.length; i++) _newValues[i].text.trim()];
    if (options.any((o) => o.isEmpty)) return ref.read(codToastProvider.notifier).show(CodToastData(l.productAddVariantInvalid));
    if (!await addVariantOf(context, ref, widget.productId, options)) return;
    for (final controller in _newValues) {
      controller.clear();
    }
  }
}

/// « Noms alternatifs »: the words customers use for this product, which the AI matches.
class _AltNames extends StatelessWidget {
  const _AltNames({required this.product, required this.controller, required this.onAdd, required this.onRemove});

  final Product product;
  final TextEditingController controller;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.productAltNames, style: CodText.label.copyWith(color: c.text)),
        const SizedBox(height: 6),
        Text(l.productAltHint, style: CodText.caption.copyWith(color: c.textMuted)),
        const SizedBox(height: 2),
        CodChipWrap(
          children: [
            for (final name in product.altNames)
              // `dir="auto"`: an Arabic name carries its remove button on the left.
              Directionality(
                textDirection: autoDirection(name, fallback: Directionality.of(context)),
                child: CodChip(label: name, onTap: null, onRemove: () => onRemove(name), removeLabel: l.productAltRemove(name)),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          spacing: CodSpace.space2,
          children: [
            Expanded(
              child: CodTextField(
                semanticLabel: l.productAltFieldLabel,
                placeholder: l.productAltPlaceholder,
                controller: controller,
                onSubmitted: (_) => onAdd(),
              ),
            ),
            CodButton(label: l.productAltAdd, variant: CodButtonVariant.outline, onPressed: onAdd),
          ],
        ),
      ],
    );
  }
}

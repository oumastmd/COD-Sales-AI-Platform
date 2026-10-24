import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../core/bidi.dart';
import '../../data/models/product.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';
import '../../ui/labels/enum_labels.dart';
import 'catalog_actions.dart';
import 'product_gallery.dart';
import 'variant_list.dart';

/// « Fiche d'un bijou »: its picture per finish, its name, type, price, description, other names and variants.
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
  Metal? _metal;
  bool _loaded = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    _newAlt.dispose();
    super.dispose();
  }

  Product? _find(List<Product> products) => products.where((p) => p.id == widget.productId).firstOrNull ?? products.firstOrNull;

  /// Applies [edit] to the product as it is now and saves it.
  void _edit(Product Function(Product product) edit) {
    // Only this jewel: while it is not in the list yet (just created), the screen shows another one and must not write to it.
    final product = (ref.read(productsProvider).value ?? const <Product>[]).where((p) => p.id == widget.productId).firstOrNull;
    if (product != null) ref.read(catalogRepositoryProvider).saveProduct(edit(product));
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
    if (!_loaded) {
      _name.text = product.name;
      _price.text = '${product.price}';
      _description.text = product.description;
      _loaded = true;
    }
    final metal = product.metals.contains(_metal) ? _metal! : product.metals.first;
    final desktop = context.isDesktop;

    final left = <Widget>[
      ProductGallery(product: product, metal: metal, onPick: (m) => setState(() => _metal = m)),
      const SizedBox(height: CodSpace.space3),
      Text(l.productPhotoNote, style: CodText.caption.copyWith(color: c.textMuted)),
      const SizedBox(height: CodSpace.space3),
      CodTextField(label: l.productName, controller: _name, onChanged: (text) => _edit((p) => p.copyWith(name: text))),
      const SizedBox(height: CodSpace.space3),
      CodChoiceField(
        label: l.productType,
        chips: [
          for (final category in const [
            ProductCategory.ring,
            ProductCategory.necklace,
            ProductCategory.bracelet,
            ProductCategory.bangle,
            ProductCategory.earrings,
            ProductCategory.jewelrySet,
          ])
            CodChip(label: category.label(l), selected: product.category == category, onTap: () => _edit((p) => p.copyWith(category: category))),
        ],
      ),
      const SizedBox(height: CodChoiceField.gapAfter),
      CodTextField(
        label: l.productPrice,
        controller: _price,
        suffix: 'DH',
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
      Wrap(
        spacing: 6,
        runSpacing: -2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(l.productAddVariant, style: CodText.bodySm.copyWith(color: c.textMuted)),
          for (final m in Metal.values)
            CodChip(label: m.label(l), leading: CodMetalDot(m), onTap: () => _addVariant(m)),
        ],
      ),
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

  Future<void> _addVariant(Metal metal) async {
    await addVariantOf(context, ref, widget.productId, metal);
    if (mounted) setState(() => _metal = metal);
  }
}

/// « Noms alternatifs »: the words customers use for this jewel, which the AI matches.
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

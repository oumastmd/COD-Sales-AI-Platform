import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/clock.dart';
import '../../data/models/offer.dart';
import '../../data/models/product.dart';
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
import '../../ui/components/cod_list_state.dart';
import '../../ui/components/cod_states.dart';
import '../../ui/components/cod_text_field.dart';
import 'add_product_sheet.dart';
import '../categories/category_sheet.dart';
import 'product_actions.dart';
import 'products_state.dart';
import 'product_tile.dart';

extension ProductStatusFilterLabel on ProductStatusFilter {
  String label(AppLocalizations l) => switch (this) {
    ProductStatusFilter.all => l.catalogFilterAll,
    ProductStatusFilter.outOfStock => l.catalogFilterOut,
    ProductStatusFilter.missingPhoto => l.catalogFilterPhoto,
  };
}

/// « Produits »: the products as a grid, with the category strip, the search, the attention filters, the links to categories,
/// packs and offers, and what needs attention.
class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    final chosen = ref.watch(productsCategoryProvider);
    // The active categories, and the chosen one even when it is off (opened from « Catégories »): the filter always shows.
    final allCategories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final categories = [for (final c in allCategories) if (c.active || c.id == chosen) c];
    // A category deleted meanwhile filters nothing.
    final categoryId = categories.any((c) => c.id == chosen) ? chosen : null;
    final status = ref.watch(productsStatusProvider);
    final search = ref.watch(productsSearchProvider);
    final display = ref.watch(listDisplayProvider);
    final visible = filterProducts(products, categoryId: categoryId, status: status, search: search);
    final desktop = context.isDesktop;
    final noCategory = allCategories.isEmpty && products.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navProducts,
          showBack: false,
          actions: [
            CodButton(label: l.catalogAdd, icon: CodIcons.plus, size: CodButtonSize.small, onPressed: () => addProduct(context)),
          ],
        ),
        CodChipStrip(
          chips: [
            CodChip(label: l.catalogFilterAll, count: products.length, selected: categoryId == null, onTap: () => ref.read(productsCategoryProvider.notifier).set(null)),
            for (final category in categories)
              CodChip(
                label: category.name,
                count: products.where((p) => p.categoryId == category.id).length,
                selected: categoryId == category.id,
                onTap: () => ref.read(productsCategoryProvider.notifier).set(category.id),
              ),
          ],
        ),
        Expanded(
          child: CodBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CodTextField(
                  semanticLabel: l.catalogSearch,
                  placeholder: l.catalogSearch,
                  prefixIcon: CodIcons.search,
                  // The search is kept when the seller comes back to the screen: the box shows it.
                  initialValue: search,
                  onChanged: (text) => ref.read(productsSearchProvider.notifier).set(text),
                ),
                CodChipStrip(
                  top: 0,
                  chips: [
                    for (final f in ProductStatusFilter.values.skip(1))
                      CodChip(
                        label: f.label(l),
                        count: products.where(f.matches).length,
                        selected: status == f,
                        onTap: () => ref.read(productsStatusProvider.notifier).set(status == f ? ProductStatusFilter.all : f),
                      ),
                  ],
                ),
                const _LinkTiles(),
                const SizedBox(height: CodSpace.space3),
                _Alerts(products: products),
                switch (display) {
                  ListDisplay.loading => _Grid(columns: desktop ? 4 : 2, fixedHeight: 230, children: [for (var i = 0; i < 4; i++) const CodSkeleton(height: 230)]),
                  ListDisplay.error => CodEmptyState(
                    title: l.catalogLoadError,
                    action: CodButton(
                      label: l.actionRetry,
                      variant: CodButtonVariant.outline,
                      onPressed: () => ref.read(listDisplayProvider.notifier).set(ListDisplay.normal),
                    ),
                  ),
                  ListDisplay.empty => _Empty(l: l, noCategory: noCategory),
                  ListDisplay.normal when products.isEmpty => _Empty(l: l, noCategory: noCategory),
                  ListDisplay.normal when visible.isEmpty => CodEmptyState(icon: CodIcons.search, title: l.catalogNoResult),
                  ListDisplay.normal => _Grid(
                    columns: desktop ? 4 : 2,
                    children: [for (final product in visible) ProductTile(key: ValueKey(product.id), product: product, onTap: () => openProduct(context, product.id))],
                  ),
                },
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.l, required this.noCategory});

  final AppLocalizations l;

  /// The shop has no category yet: the first step is to create one.
  final bool noCategory;

  @override
  Widget build(BuildContext context) => noCategory
      ? CodEmptyState(
          icon: CodIcons.layers,
          title: l.catalogNoCategoryTitle,
          message: l.catalogNoCategoryHint,
          action: Consumer(builder: (context, ref, _) => CodButton(label: l.catalogNoCategoryAction, icon: CodIcons.plus, onPressed: () => showCategorySheet(context))),
        )
      : CodEmptyState(icon: CodIcons.box, title: l.catalogEmptyTitle, message: l.catalogEmptyHint);
}

/// Rows of [columns] tiles, 12 px apart; the tiles of a row are as tall as the tallest (`display: grid`).
class _Grid extends StatelessWidget {
  const _Grid({required this.columns, required this.children, this.fixedHeight});

  final int columns;
  final List<Widget> children;

  /// Skeletons have a height of their own, tiles take the one of their row.
  final double? fixedHeight;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      final cells = [
        for (var i = 0; i < columns; i++)
          Expanded(child: start + i < children.length ? children[start + i] : const SizedBox.shrink()),
      ];
      final row = Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: CodSpace.space3, children: cells);
      rows.add(fixedHeight == null ? IntrinsicHeight(child: row) : SizedBox(height: fixedHeight, child: row));
    }
    return Column(spacing: CodSpace.space3, children: rows);
  }
}

/// The links under the filters: « Catégories » and « Packs et offres » (`tile`), each with a count.
class _LinkTiles extends ConsumerWidget {
  const _LinkTiles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(clockProvider);
    final categories = (ref.watch(categoriesProvider).value ?? const <Category>[]).length;
    final packs = (ref.watch(packsProvider).value ?? const <Pack>[]).length;
    final offers = (ref.watch(offersProvider).value ?? const <Offer>[]).where((o) => o.active && !o.isPast(now)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CodSpace.space3,
      children: [
        _LinkTile(screen: AppScreen.categories, title: l.navCategories, sub: l.categoriesCount(categories)),
        _LinkTile(screen: AppScreen.packs, title: l.navPacks, sub: '${l.catalogPacksCount(packs)} · ${l.catalogActiveOffers(offers)}'),
      ],
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({required this.screen, required this.title, required this.sub});

  final AppScreen screen;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return CodCard(
      onTap: () => context.openScreen(screen),
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: 14),
      semanticLabel: '$title. $sub',
      child: ExcludeSemantics(
        child: Row(
          spacing: CodSpace.space1,
          children: [
            CodIconAvatar(icon: screen.icon, fg: c.accentInk, bg: c.accentSoft, size: 40, iconSize: CodSize.iconMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: CodText.label.copyWith(color: c.text)),
                  Text(sub, style: CodText.caption.copyWith(color: c.textMuted)),
                ],
              ),
            ),
            CodIcon(CodIcons.chevronRight, size: CodSize.iconSm, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

/// « 2 variantes en rupture · 1 photo manquante… » (`hasAlerts`).
class _Alerts extends StatelessWidget {
  const _Alerts({required this.products});

  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final out = products.fold(0, (n, p) => n + p.outOfStockCount);
    final missing = products.fold(0, (n, p) => n + p.missingPhotoCount);
    if (out + missing == 0) return const SizedBox.shrink();
    final text = [if (out > 0) l.catalogAlertOut(out), if (missing > 0) l.catalogAlertPhoto(missing)].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: CodSpace.space3),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: 10),
        decoration: BoxDecoration(color: c.warningSoft, borderRadius: BorderRadius.circular(12)),
        child: Row(
          spacing: CodSpace.space2,
          children: [
            CodIcon(CodIcons.alert, size: CodSize.iconSm, color: c.warning),
            Expanded(child: Text(text, style: CodText.bodySm.copyWith(color: c.warning))),
          ],
        ),
      ),
    );
  }
}

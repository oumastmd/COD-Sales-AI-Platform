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
import 'catalog_actions.dart';
import 'catalog_state.dart';
import 'product_tile.dart';

extension CatalogFilterLabel on CatalogFilter {
  String label(AppLocalizations l) => switch (this) {
    CatalogFilter.all => l.catalogFilterAll,
    CatalogFilter.outOfStock => l.catalogFilterOut,
    CatalogFilter.missingPhoto => l.catalogFilterPhoto,
    CatalogFilter.rings => l.catalogFilterRings,
    CatalogFilter.necklaces => l.catalogFilterNecklaces,
    CatalogFilter.bracelets => l.catalogFilterBracelets,
    CatalogFilter.earrings => l.catalogFilterEarrings,
    CatalogFilter.sets => l.catalogFilterSets,
  };
}

/// « Catalogue »: the jewels as a grid, with the filters, the link to packs and offers, and what needs attention.
class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    final filter = ref.watch(catalogFilterProvider);
    final display = ref.watch(listDisplayProvider);
    final visible = [
      for (final product in products)
        if (filter.matches(product)) product,
    ];
    final desktop = context.isDesktop;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navCatalog,
          showBack: false,
          actions: [
            CodButton(label: l.catalogAdd, icon: CodIcons.plus, size: CodButtonSize.small, onPressed: () => addProduct(context, ref)),
          ],
        ),
        CodChipStrip(
          chips: [
            for (final f in CatalogFilter.values)
              CodChip(
                label: f.label(l),
                count: products.where(f.matches).length,
                selected: filter == f,
                onTap: () => ref.read(catalogFilterProvider.notifier).set(f),
              ),
          ],
        ),
        Expanded(
          child: CodBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _PacksTile(),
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
                  ListDisplay.empty => _Empty(l: l),
                  ListDisplay.normal when visible.isEmpty => _Empty(l: l),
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
  const _Empty({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) => CodEmptyState(icon: CodIcons.ring, title: l.catalogEmptyTitle, message: l.catalogEmptyHint);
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

/// « Packs et offres » (`tile`): leads to the packs, with how many parures and active offers there are.
class _PacksTile extends ConsumerWidget {
  const _PacksTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final now = ref.watch(clockProvider);
    final sets = (ref.watch(packsProvider).value ?? const <Pack>[]).where((p) => p.category == ProductCategory.jewelrySet).length;
    final offers = (ref.watch(offersProvider).value ?? const <Offer>[]).where((o) => o.active && !o.isPast(now)).length;
    final sub = '${l.catalogSetsCount(sets)} · ${l.catalogActiveOffers(offers)}';
    return CodCard(
      onTap: () => context.openScreen(AppScreen.packs),
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: 14),
      semanticLabel: '${l.navPacks}. $sub',
      child: ExcludeSemantics(
        child: Row(
          spacing: CodSpace.space1,
          children: [
            CodIconAvatar(icon: CodIcons.tag, fg: c.accentInk, bg: c.accentSoft, size: 40, iconSize: CodSize.iconMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.navPacks, style: CodText.label.copyWith(color: c.text)),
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

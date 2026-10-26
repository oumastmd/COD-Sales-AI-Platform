import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../app/navigation.dart';
import '../../app/screens.dart';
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
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_list_state.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_states.dart';
import '../../ui/components/cod_switch.dart';
import '../../ui/components/cod_toast.dart';
import '../products/products_state.dart';
import 'category_sheet.dart';

/// « Catégories »: how the shop groups its products. The AI presents the active categories first, then the products of the
/// one the customer picks. Drag to reorder, switch off to hide, touch to see the products.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final counts = <String, int>{};
    for (final product in ref.watch(productsProvider).value ?? const <Product>[]) {
      counts[product.categoryId] = (counts[product.categoryId] ?? 0) + 1;
    }
    final display = ref.watch(listDisplayProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navCategories,
          leading: CodIconButton(icon: CodIcons.chevronLeft, semanticLabel: l.navBack, onPressed: context.goBack),
          actions: [
            CodButton(label: l.categoriesAdd, icon: CodIcons.plus, size: CodButtonSize.small, onPressed: () => showCategorySheet(context)),
          ],
        ),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.isDesktop ? 880 : double.infinity),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.categoriesIntro, style: CodText.bodySm.copyWith(color: c.textMuted)),
                  const SizedBox(height: CodSpace.space3),
                  switch (display) {
                    ListDisplay.loading => const Column(spacing: CodSpace.space2, children: [CodSkeleton(height: 64), CodSkeleton(height: 64), CodSkeleton(height: 64)]),
                    ListDisplay.error => CodEmptyState(
                      title: l.categoriesLoadError,
                      action: CodButton(label: l.actionRetry, variant: CodButtonVariant.outline, onPressed: () => ref.read(listDisplayProvider.notifier).set(ListDisplay.normal)),
                    ),
                    ListDisplay.empty => CodEmptyState(icon: CodIcons.layers, title: l.categoriesEmptyTitle, message: l.categoriesEmptyHint),
                    ListDisplay.normal when categories.isEmpty => CodEmptyState(icon: CodIcons.layers, title: l.categoriesEmptyTitle, message: l.categoriesEmptyHint),
                    ListDisplay.normal => _CategoryList(categories: categories, counts: counts),
                  },
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryList extends ConsumerStatefulWidget {
  const _CategoryList({required this.categories, required this.counts});

  final List<Category> categories;
  final Map<String, int> counts;

  @override
  ConsumerState<_CategoryList> createState() => _CategoryListState();
}

class _CategoryListState extends ConsumerState<_CategoryList> {
  /// The order the seller just gave, shown until the database has it (it is written one row at a time, and a second move
  /// starts from the first).
  List<String>? _order;
  Future<void> _writing = Future.value();

  List<Category> get _shown {
    final order = _order;
    final categories = widget.categories;
    if (order == null) return categories;
    final ids = [for (final c in categories) c.id];
    if (ids.join(',') == order.join(',')) {
      _order = null;
      return categories;
    }
    int at(Category c) {
      final i = order.indexOf(c.id);
      return i < 0 ? order.length : i;
    }
    return [...categories]..sort((a, b) => at(a).compareTo(at(b)));
  }

  void _move(List<Category> categories, int from, int to) {
    final ids = [for (final c in categories) c.id];
    if (to < 0 || to >= ids.length || from == to) return;
    ids.insert(to, ids.removeAt(from));
    setState(() => _order = ids);
    final repository = ref.read(catalogRepositoryProvider);
    _writing = _writing.then((_) => repository.reorderCategories(ids));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final categories = _shown;
    final counts = widget.counts;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: c.surface, border: Border.all(color: c.border), borderRadius: BorderRadius.circular(CodSpace.radiusLg)),
      child: ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: categories.length,
        // The row being dragged keeps the card's look.
        proxyDecorator: (child, _, _) => Material(color: c.surface, child: child),
        onReorderItem: (from, to) => _move(categories, from, to),
        itemBuilder: (context, index) {
          final category = categories[index];
          return CodListScope(
            key: ValueKey(category.id),
            hasDivider: index < categories.length - 1,
            child: _CategoryRow(
              category: category,
              index: index,
              productCount: counts[category.id] ?? 0,
              onUp: index == 0 ? null : () => _move(categories, index, index - 1),
              onDown: index == categories.length - 1 ? null : () => _move(categories, index, index + 1),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryRow extends ConsumerWidget {
  const _CategoryRow({required this.category, required this.index, required this.productCount, required this.onUp, required this.onDown});

  final Category category;
  final int index;
  final int productCount;
  final VoidCallback? onUp;
  final VoidCallback? onDown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: l.categoryMoveUp(category.name)): ?onUp,
        CustomSemanticsAction(label: l.categoryMoveDown(category.name)): ?onDown,
      },
      child: CodRowBox(
        child: Row(
          spacing: CodSpace.space3,
          children: [
            ReorderableDragStartListener(
              index: index,
              child: Semantics(label: l.categoryDragLabel(category.name), child: CodIcon(CodIcons.grip, size: CodSize.iconMd, color: c.textMuted)),
            ),
            Expanded(
              child: CodPressable(
                onTap: () {
                  ref.read(productsCategoryProvider.notifier).set(category.id);
                  context.openTab(AppScreen.products);
                },
                semanticLabel: l.categoryOpenProducts(category.name),
                borderRadius: BorderRadius.circular(CodSpace.radiusMd),
                scaleOnPress: false,
                builder: (context, state) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: CodSpace.space2,
                      children: [
                        Flexible(child: Text(category.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.label.copyWith(color: category.active ? c.text : c.textMuted))),
                        if (!category.active) CodTag(label: l.categoryInactiveTag),
                      ],
                    ),
                    Text(
                      [l.categoryProducts(productCount), if (category.description.isNotEmpty) category.description].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CodText.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            CodIconButton(icon: CodIcons.pencil, semanticLabel: l.categorySheetEdit, onPressed: () => showCategorySheet(context, category: category)),
            CodSwitch(
              value: category.active,
              semanticLabel: l.categoryActiveLabel(category.name),
              onChanged: (active) {
                ref.read(catalogRepositoryProvider).saveCategory(category.copyWith(active: active));
                ref.read(codToastProvider.notifier).show(CodToastData(active ? l.toastCategoryOn(category.name) : l.toastCategoryOff(category.name)));
              },
            ),
          ],
        ),
      ),
    );
  }
}

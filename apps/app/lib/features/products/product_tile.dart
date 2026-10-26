import 'package:flutter/material.dart';

import '../../core/bidi.dart';
import '../../core/formats.dart';
import '../../data/models/product.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/components/cod_stored_image.dart';

/// A product of the grid (`tile`): its photo, name, price and category, stock, and what needs attention.
class ProductTile extends StatelessWidget {
  const ProductTile({super.key, required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  /// Height of a tile for a given width: the square drawing plus 112 px of text and padding (all tiles of a row share it).
  static double heightFor(double width) => width + 112;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final out = product.outOfStockCount;
    final missing = product.missingPhotoCount;
    final ready = out == 0 && missing == 0;
    final stock = l.catalogStockLine(product.totalStock, l.variantCount(product.variants.length));
    return CodCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      semanticLabel: '${product.name}, ${dh(product.price)}, $stock',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(12)),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _Picture(product: product),
                    if (product.bestSeller)
                      PositionedDirectional(
                        top: CodSpace.space2,
                        start: CodSpace.space2,
                        child: CodTag(label: l.catalogBestSeller, tone: CodTagTone.accent, icon: CodIcons.star),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: CodSpace.space2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CodSpace.space1),
              child: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.label.copyWith(color: c.text)),
            ),
            const SizedBox(height: CodSpace.space2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CodSpace.space1),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: CodSpace.space2,
                children: [
                  Flexible(
                    child: Text(context.ltr(dh(product.price)), maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.price.copyWith(color: c.text)),
                  ),
                  Flexible(
                    child: Text(product.categoryName, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.caption.copyWith(color: c.textMuted)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: CodSpace.space2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CodSpace.space1),
              child: Text(stock, style: CodText.caption.copyWith(color: c.textMuted)),
            ),
            const SizedBox(height: CodSpace.space2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CodSpace.space1),
              child: Wrap(
                spacing: CodSpace.space1,
                runSpacing: CodSpace.space1,
                children: [
                  if (out > 0) CodTag(label: l.catalogOutBadge(out), tone: CodTagTone.danger),
                  if (missing > 0) CodTag(label: l.catalogMissingPhoto, tone: CodTagTone.warning),
                  if (ready) CodTag(label: l.catalogReady, tone: CodTagTone.success),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The real photo of the first variant that has one, else the product icon.
class _Picture extends StatelessWidget {
  const _Picture({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    const art = CodProductArt(size: 56);
    final path = product.variants.where((v) => v.photoPath != null).map((v) => v.photoPath!).firstOrNull;
    if (path == null) return art;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CodStoredImage(bucket: 'product-media', path: path, width: double.infinity, height: double.infinity, fallback: art),
    );
  }
}

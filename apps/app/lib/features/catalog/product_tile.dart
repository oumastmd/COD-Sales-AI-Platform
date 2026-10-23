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

/// A jewel of the catalog grid (`tile`): its drawing, name, price and finishes, stock, and what needs attention.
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
                    CodJewelArt(category: product.category, color: metalColor(c, product.metals.first), size: 96),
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
                children: [
                  Flexible(
                    child: Text(context.ltr(dh(product.price)), maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.price.copyWith(color: c.text)),
                  ),
                  Row(
                    spacing: CodSpace.space1,
                    children: [for (final metal in product.metals) CodMetalDot(metal)],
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

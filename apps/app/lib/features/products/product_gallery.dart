import 'package:flutter/material.dart';

import '../../core/bidi.dart';
import '../../core/formats.dart';
import '../../data/models/product.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_stored_image.dart';

/// The picture of the selected variant, the variants to pick from (with a « ! » where a photo is missing), and the length of
/// the video (`ph`).
class ProductGallery extends StatelessWidget {
  const ProductGallery({super.key, required this.product, required this.variant, required this.onPick});

  final Product product;
  final Variant variant;
  final ValueChanged<Variant> onPick;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final label = variant.label;
    const art = CodProductArt(size: 120);
    final path = variant.photoPath;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              alignment: Alignment.center,
              fit: StackFit.expand,
              children: [
                if (path == null) const Center(child: art) else CodStoredImage(bucket: 'product-media', path: path, width: double.infinity, height: double.infinity, fallback: const Center(child: art)),
                PositionedDirectional(
                  bottom: 10,
                  start: 10,
                  child: CodTag(label: label.isEmpty ? l.productRealPhoto : l.productPhotoTag(label), tone: CodTagTone.neutral),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: CodSpace.space3),
        Wrap(
          spacing: CodSpace.space2,
          runSpacing: CodSpace.space2,
          children: [
            if (product.variants.length > 1)
              for (final v in product.variants) _VariantThumb(variant: v, name: product.name, selected: v.id == variant.id, onTap: () => onPick(v)),
            _VideoThumb(video: product.video),
          ],
        ),
      ],
    );
  }
}

class _VariantThumb extends StatelessWidget {
  const _VariantThumb({required this.variant, required this.name, required this.selected, required this.onTap});

  final Variant variant;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final radius = BorderRadius.circular(12);
    const art = CodProductArt(size: 28);
    final path = variant.photoPath;
    return CodPressable(
      onTap: onTap,
      semanticLabel: variant.label.isEmpty ? name : variant.label,
      selected: selected,
      borderRadius: radius,
      scaleOnPress: false,
      builder: (context, state) => Container(
        width: 64,
        height: 64,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surfaceSunken,
          borderRadius: radius,
          border: Border.all(color: selected ? c.brandPrimary : Colors.transparent, width: 2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (path == null) art else CodStoredImage(bucket: 'product-media', path: path, width: 64, height: 64, fallback: art),
            if (!variant.hasPhoto)
              PositionedDirectional(
                top: 0,
                end: 0,
                child: Container(
                  width: 16,
                  height: 16,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.warning, borderRadius: BorderRadius.circular(CodSpace.radiusFull)),
                  child: Text('!', style: CodText.labelSm.copyWith(fontSize: 12, height: 1, letterSpacing: 0, color: c.onDanger)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VideoThumb extends StatelessWidget {
  const _VideoThumb({required this.video});

  final Duration? video;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 2,
        children: [
          CodIcon(CodIcons.video, color: c.textMuted),
          Text(
            context.ltr(video == null ? '—' : mmss(video!)),
            style: CodText.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}

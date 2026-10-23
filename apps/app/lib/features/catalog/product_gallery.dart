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
import '../../ui/labels/enum_labels.dart';

/// The picture of the jewel in the selected finish, the finishes to pick from (with a « ! » where a photo is missing),
/// and the length of the video (`ph`, `MetalPicker`).
class ProductGallery extends StatelessWidget {
  const ProductGallery({super.key, required this.product, required this.metal, required this.onPick});

  final Product product;
  final Metal metal;
  final ValueChanged<Metal> onPick;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: Container(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CodJewelArt(category: product.category, color: metalColor(c, metal), size: 180),
                PositionedDirectional(
                  bottom: 10,
                  start: 10,
                  child: CodTag(label: l.productMetalPhoto(metal.label(l)), tone: CodTagTone.neutral),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: CodSpace.space3),
        Row(
          spacing: CodSpace.space2,
          children: [
            for (final m in product.metals)
              _MetalThumb(
                product: product,
                metal: m,
                selected: m == metal,
                missingPhoto: product.variants.any((v) => v.metal == m && !v.hasPhoto),
                onTap: () => onPick(m),
              ),
            _VideoThumb(video: product.video),
          ],
        ),
      ],
    );
  }
}

class _MetalThumb extends StatelessWidget {
  const _MetalThumb({required this.product, required this.metal, required this.selected, required this.missingPhoto, required this.onTap});

  final Product product;
  final Metal metal;
  final bool selected;
  final bool missingPhoto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final radius = BorderRadius.circular(12);
    return CodPressable(
      onTap: onTap,
      semanticLabel: metal.label(l),
      selected: selected,
      borderRadius: radius,
      scaleOnPress: false,
      builder: (context, state) => Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: c.surfaceSunken,
          borderRadius: radius,
          border: Border.all(color: selected ? c.brandPrimary : Colors.transparent, width: 2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            CodJewelArt(category: product.category, color: metalColor(c, metal), size: 44),
            if (missingPhoto)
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

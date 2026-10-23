import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bidi.dart';
import '../../data/models/product.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_stored_image.dart';
import '../../ui/components/cod_wrap_row.dart';
import '../../ui/labels/enum_labels.dart';
import 'catalog_actions.dart';

/// « Variantes et stock » (`VariantEditor`): one row per finish and size, with its stock to adjust and its real photo.
class VariantList extends ConsumerWidget {
  const VariantList({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) => CodList(
    children: [
      for (final variant in product.variants)
        _VariantRow(
          key: ValueKey(variant.id),
          variant: variant,
          category: product.category,
          onLess: () => ref.read(catalogRepositoryProvider).adjustStock(product.id, variant.id, -1),
          onMore: () => ref.read(catalogRepositoryProvider).adjustStock(product.id, variant.id, 1),
          onAddPhoto: () => addVariantPhoto(context, ref, product.id, variant.id),
        ),
    ],
  );
}

double _textWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  return painter.width;
}

/// A variant row (`li` with `flex-wrap: wrap; gap: 10px`): the label takes the room left on its line, and a part that does
/// not fit goes to the next line.
class _VariantRow extends StatelessWidget {
  const _VariantRow({
    super.key,
    required this.variant,
    required this.category,
    required this.onLess,
    required this.onMore,
    required this.onAddPhoto,
  });

  final Variant variant;
  final ProductCategory category;
  final VoidCallback onLess;
  final VoidCallback onMore;
  final VoidCallback onAddPhoto;

  static const _stepperWidth = 36 + 4 + 28 + 4 + 36.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final label = variant.size == null ? variant.metal.label(l) : '${variant.metal.label(l)} · ${variant.size}';
    final out = variant.outOfStock;
    final low = variant.stock > 0 && variant.stock <= 2;
    final caption = out ? l.productVariantOut : (low ? l.productVariantLow : null);
    final captionColor = out ? c.danger : c.warning;

    final labelStyle = CodText.label.copyWith(color: c.text);
    final captionStyle = CodText.caption.copyWith(color: captionColor);
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: labelStyle),
        if (caption != null) Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: captionStyle),
      ],
    );
    final infoWidth = [_textWidth(context, label, labelStyle), if (caption != null) _textWidth(context, caption, captionStyle)].reduce((a, b) => a > b ? a : b);

    final stepper = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: CodSpace.space1,
      children: [
        _StepButton(icon: CodIcons.minus, label: l.productStockLess, onTap: onLess),
        SizedBox(
          width: 28,
          child: Text(context.ltr('${variant.stock}'), textAlign: TextAlign.center, style: labelStyle.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
        ),
        _StepButton(icon: CodIcons.plus, label: l.productStockMore, onTap: onMore),
      ],
    );

    final Widget photo;
    final double photoWidth;
    if (variant.hasPhoto) {
      final drawing = CodPhoto(category: category, metal: variant.metal, width: 40, height: 40, artSize: 30);
      final path = variant.photoPath;
      photo = Tooltip(
        message: l.productRealPhoto,
        child: path == null
            ? drawing
            : ClipRRect(borderRadius: BorderRadius.circular(CodSpace.radiusSm), child: CodStoredImage(bucket: 'product-media', path: path, width: 40, height: 40, fallback: drawing)),
      );
      photoWidth = 40;
    } else {
      photo = _AddPhotoButton(label: l.productAddPhoto, onTap: onAddPhoto);
      photoWidth = _AddPhotoButton.widthFor(context, l.productAddPhoto);
    }

    return CodRowBox(
      child: CodWrapRow(
        parts: [
          CodWrapPart(child: CodMetalDot(variant.metal), width: 16),
          CodWrapPart(child: info, width: infoWidth, grows: true),
          CodWrapPart(child: stepper, width: _stepperWidth),
          CodWrapPart(child: photo, width: photoWidth),
        ],
      ),
    );
  }
}

/// − and + around the stock (`ibtn` with a border, 36 px).
class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.label, required this.onTap});

  final CodIcons icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final radius = BorderRadius.circular(CodSpace.radiusFull);
    return CodPressable(
      onTap: onTap,
      semanticLabel: label,
      borderRadius: radius,
      builder: (context, state) => Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: state.hovered || state.pressed ? c.surfaceHover : Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(color: c.borderStrong),
        ),
        child: Center(child: CodIcon(icon, size: CodSize.iconSm, color: c.text)),
      ),
    );
  }
}

/// « Ajouter la photo » in warning colours (`btn btn-sm` on `warning-soft`).
class _AddPhotoButton extends StatelessWidget {
  const _AddPhotoButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  static TextStyle _style(BuildContext context) => CodText.label.copyWith(fontSize: 13, color: context.cod.warning);

  /// 12 px of padding, the 16 px icon, 8 px, the text, 12 px.
  static double widthFor(BuildContext context, String label) => 12 + 16 + 8 + _textWidth(context, label, _style(context)) + 12;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final radius = BorderRadius.circular(CodSpace.radiusMd);
    return CodPressable(
      onTap: onTap,
      borderRadius: radius,
      builder: (context, state) => Container(
        height: CodSize.controlH,
        padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3),
        decoration: BoxDecoration(color: c.warningSoft, borderRadius: radius),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: CodSpace.space2,
          children: [
            CodIcon(CodIcons.photo, size: CodSize.iconSm, color: c.warning),
            Text(label, style: _style(context)),
          ],
        ),
      ),
    );
  }
}

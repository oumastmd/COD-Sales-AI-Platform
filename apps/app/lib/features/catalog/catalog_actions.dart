import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../data/models/product.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_toast.dart';
import '../../ui/labels/enum_labels.dart';

void openProduct(BuildContext context, String productId) => context.openScreen(AppScreen.product, productId);

/// « Ajouter »: an empty jewel at the top of the catalog, opened to be filled in (`newProduct`).
Future<void> addProduct(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final product = await ref.read(catalogRepositoryProvider).createProduct(name: l.productNewName, points: [l.productNewPoint]);
  if (!context.mounted) return;
  openProduct(context, product.id);
  ref.read(codToastProvider.notifier).show(CodToastData(l.toastProductCreated));
}

/// A photo for a variant (`addPhoto`): the AI can send it from now on.
Future<void> addVariantPhoto(BuildContext context, WidgetRef ref, String productId, String variantId) async {
  final l = AppLocalizations.of(context);
  await ref.read(catalogRepositoryProvider).addPhoto(productId, variantId);
  ref.read(codToastProvider.notifier).show(CodToastData(l.toastPhotoAdded));
}

/// A variant in another finish (`addVariant`), with no stock and no photo yet.
Future<void> addVariantOf(BuildContext context, WidgetRef ref, String productId, Metal metal) async {
  final l = AppLocalizations.of(context);
  await ref.read(catalogRepositoryProvider).addVariant(productId, metal);
  ref.read(codToastProvider.notifier).show(CodToastData(l.toastVariantAdded(metal.label(l))));
}

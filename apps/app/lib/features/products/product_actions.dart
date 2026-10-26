import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_toast.dart';

void openProduct(BuildContext context, String productId) => context.openScreen(AppScreen.product, productId);

/// A photo for a variant (`addPhoto`): the AI can send it from now on.
Future<void> addVariantPhoto(BuildContext context, WidgetRef ref, String productId, String variantId) async {
  final l = AppLocalizations.of(context);
  await ref.read(catalogRepositoryProvider).addPhoto(productId, variantId);
  ref.read(codToastProvider.notifier).show(CodToastData(l.toastPhotoAdded));
}

/// A variant with other option values (`addVariant`), with no stock and no photo yet.
Future<void> addVariantOf(BuildContext context, WidgetRef ref, String productId, List<String> options) async {
  final l = AppLocalizations.of(context);
  await ref.read(catalogRepositoryProvider).addVariant(productId, options);
  ref.read(codToastProvider.notifier).show(CodToastData(l.toastVariantAdded(options.join(' · '))));
}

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
  final toast = ref.read(codToastProvider.notifier);
  try {
    // Nothing to say when the seller cancelled the picker.
    if (await ref.read(catalogRepositoryProvider).addPhoto(productId, variantId)) toast.show(CodToastData(l.toastPhotoAdded));
  } on Object {
    toast.show(CodToastData(l.saveFailed));
  }
}

/// A variant with other option values (`addVariant`), with no stock and no photo yet. False when it could not be saved.
Future<bool> addVariantOf(BuildContext context, WidgetRef ref, String productId, List<String> options) async {
  final l = AppLocalizations.of(context);
  final toast = ref.read(codToastProvider.notifier);
  try {
    await ref.read(catalogRepositoryProvider).addVariant(productId, options);
  } on Object {
    toast.show(CodToastData(l.saveFailed));
    return false;
  }
  toast.show(CodToastData(l.toastVariantAdded(options.join(' · '))));
  return true;
}

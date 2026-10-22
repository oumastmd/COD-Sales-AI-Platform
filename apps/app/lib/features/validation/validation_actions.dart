import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/order.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_toast.dart';
import '../../ui/labels/enum_labels.dart';
import 'validation_state.dart';

/// Validates an order (`validateOrder`): the card flies away, the customer gets the confirmation, and the seller
/// has 5 seconds to undo.
Future<void> validateOrder(BuildContext context, WidgetRef ref, int orderId) async {
  final controller = ref.read(validationControllerProvider.notifier);
  if (ref.read(validationControllerProvider).flying != null) return;
  final l = AppLocalizations.of(context);
  final toast = ref.read(codToastProvider.notifier);
  final orders = ref.read(orderRepositoryProvider);
  final flight = MediaQuery.disableAnimationsOf(context) ? Duration.zero : CodProto.flyAway;
  controller.startFlying(orderId);
  await Future<void>.delayed(flight);
  await orders.validate(orderId);
  controller.done();
  toast.show(
    CodToastData(
      l.toastValidated,
      actionLabel: l.toastUndo,
      countdown: true,
      onAction: () async {
        await orders.undoValidation(orderId);
        toast.show(CodToastData(l.toastValidationUndone));
      },
    ),
  );
}

/// « Annuler la commande »: the order is cancelled.
Future<void> cancelOrder(BuildContext context, WidgetRef ref, Order order) async {
  final l = AppLocalizations.of(context);
  await ref.read(orderRepositoryProvider).setStatus(order.id, OrderStatus.cancelled);
  ref.read(codToastProvider.notifier).show(CodToastData(l.toastOrderStatus(order.id, OrderStatus.cancelled.label(l))));
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../data/models/order.dart';
import '../../data/streams.dart';

/// The validation queue: orders put off (« Plus tard »), the one to show first, the one flying away (`vskip`, `vfocus`, `flying`).
class ValidationState {
  const ValidationState({this.skipped = const [], this.focus, this.flying});

  final List<int> skipped;
  final int? focus;
  final int? flying;

  ValidationState copyWith({List<int>? skipped, int? Function()? focus, int? Function()? flying}) => ValidationState(
    skipped: skipped ?? this.skipped,
    focus: focus == null ? this.focus : focus(),
    flying: flying == null ? this.flying : flying(),
  );
}

class ValidationController extends Notifier<ValidationState> {
  @override
  ValidationState build() => const ValidationState();

  /// Opening the screen on one order (a notification) shows it first.
  void focusOn(int? orderId) => state = state.copyWith(focus: () => orderId);

  /// « Plus tard »: the order goes to the back of the queue.
  void putOff(int orderId) => state = state.copyWith(skipped: [...state.skipped.where((id) => id != orderId), orderId], focus: () => null);

  void startFlying(int orderId) => state = state.copyWith(flying: () => orderId);
  void done() => state = state.copyWith(flying: () => null, focus: () => null);
}

final validationControllerProvider = NotifierProvider<ValidationController, ValidationState>(ValidationController.new);

/// Orders waiting for validation, oldest first, those put off last, the focused one before all (`vl`).
final validationQueueProvider = Provider<List<Order>>((ref) {
  final orders = ref.watch(ordersProvider).value ?? const <Order>[];
  final state = ref.watch(validationControllerProvider);
  final now = ref.watch(clockProvider);
  final queue = orders.where((o) => o.status == OrderStatus.toValidate).toList()
    ..sort((a, b) => (now.difference(b.createdAt)).compareTo(now.difference(a.createdAt)));
  int rank(Order o) => state.skipped.contains(o.id) ? 1 : 0;
  // `sort` is not stable: keep the age order inside each group.
  final indexed = queue.indexed.toList()
    ..sort((a, b) {
      final byRank = rank(a.$2).compareTo(rank(b.$2));
      return byRank != 0 ? byRank : a.$1.compareTo(b.$1);
    });
  final ordered = [for (final (_, o) in indexed) o];
  final focused = ordered.where((o) => o.id == state.focus).firstOrNull;
  return focused == null ? ordered : [focused, ...ordered.where((o) => o.id != focused.id)];
});

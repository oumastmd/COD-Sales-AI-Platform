import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/order.dart';
import '../../data/streams.dart';

/// Counters of the navigation (tab bar, sidebar, « Plus »), as computed in the prototype's renderVals().
class NavBadges {
  const NavBadges({
    this.questions = 0,
    this.toValidate = 0,
    this.unreadConversations = 0,
    this.humanRequests = 0,
    this.catalogAlerts = 0,
    this.learned = 0,
  });

  final int questions;
  final int toValidate;

  /// Conversations with at least one unread message.
  final int unreadConversations;
  final int humanRequests;

  /// Variants out of stock or without a photo.
  final int catalogAlerts;
  final int learned;

  /// Everything waiting for the seller on the home screen.
  int get home => questions + toValidate;
}

final navBadgesProvider = Provider<NavBadges>((ref) {
  final products = ref.watch(productsProvider).value ?? const [];
  return NavBadges(
    questions: ref.watch(escalationsProvider).value?.length ?? 0,
    toValidate: ref.watch(ordersProvider).value?.where((o) => o.status == OrderStatus.toValidate).length ?? 0,
    unreadConversations: ref.watch(conversationsProvider).value?.where((c) => c.unread > 0).length ?? 0,
    humanRequests: ref.watch(humanRequestsProvider).value?.where((h) => !h.done).length ?? 0,
    catalogAlerts: products.fold(0, (n, p) => n + p.variants.where((v) => v.outOfStock || !v.hasPhoto).length),
    learned: ref.watch(learnedProvider).value?.length ?? 0,
  );
});

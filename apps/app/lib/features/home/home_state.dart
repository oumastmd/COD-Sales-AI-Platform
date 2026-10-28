import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config.dart';
import '../../core/clock.dart';
import '../../data/models/activity.dart';
import '../../data/models/conversation.dart';
import '../../data/models/customer.dart';
import '../../data/models/escalation.dart';
import '../../data/models/order.dart';
import '../../data/models/settings.dart';
import '../../data/models/stats.dart';
import '../../data/streams.dart';

/// What the home screen shows, computed from the repositories (`rvHome` in the prototype).
class HomeState {
  const HomeState({
    required this.settings,
    required this.aiConversations,
    required this.questions,
    required this.oldestQuestionCustomer,
    required this.toValidate,
    required this.openRequests,
    required this.activity,
    required this.ledger,
    required this.stats,
    required this.learnedCount,
    required this.ordersToday,
    required this.revenueToday,
  });

  final AiSettings settings;

  /// Conversations the AI is answering right now.
  final int aiConversations;
  final List<Escalation> questions;

  /// Who asked the first question; null for a sandbox test.
  final Customer? oldestQuestionCustomer;
  final List<Order> toValidate;
  final List<HumanRequest> openRequests;

  /// The latest 5 lines.
  final List<Activity> activity;
  final CostLedger ledger;
  final ShopStats stats;
  final int learnedCount;
  final int ordersToday;
  final int revenueToday;

  Escalation? get firstQuestion => questions.isEmpty ? null : questions.first;
  int get toDo => questions.length + toValidate.length + openRequests.length;
  int get notificationCount => questions.length + toValidate.length;
  int get toValidateTotal => toValidate.fold(0, (sum, o) => sum + o.total);

  /// The order waiting the longest.
  Order? get oldestToValidate => toValidate.isEmpty ? null : toValidate.reduce((a, b) => a.createdAt.isBefore(b.createdAt) ? a : b);

  double get dayCost => ledger.todayTotal;
  double get costPerOrder => ordersToday == 0 ? 0 : dayCost / ordersToday;
  double get monthCost => ledger.monthTotal;
  double get budgetShare => stats.monthlyBudget == 0 ? 0 : monthCost / stats.monthlyBudget;
}

final homeStateProvider = Provider<HomeState?>((ref) {
  final settings = ref.watch(settingsProvider).value;
  final conversations = ref.watch(conversationsProvider).value;
  final questions = ref.watch(escalationsProvider).value;
  final orders = ref.watch(ordersProvider).value;
  final requests = ref.watch(humanRequestsProvider).value;
  final activity = ref.watch(activityProvider).value;
  final ledger = ref.watch(costsProvider).value;
  final stats = ref.watch(shopStatsProvider).value;
  final learned = ref.watch(learnedProvider).value;
  if (settings == null ||
      conversations == null ||
      questions == null ||
      orders == null ||
      requests == null ||
      activity == null ||
      ledger == null ||
      stats == null ||
      learned == null) {
    return null;
  }
  final customers = ref.watch(customersByIdProvider);
  final byId = ref.watch(conversationsByIdProvider);
  final first = questions.isEmpty ? null : questions.first;
  // Demo: orders created after the app started (guided demo, manual orders) add to the day's figures. Live: the figures of the day
  // are the server's (recomputed every minute from the shop's own orders); adding the orders seen here would count them twice, and
  // every order made since the reference date of the demo would count as today's.
  final live = ref.watch(appConfigProvider).isLive;
  final fresh = live ? const <Order>[] : orders.where((o) => !o.createdAt.isBefore(referenceNow)).toList();
  return HomeState(
    settings: settings,
    aiConversations: conversations.where((c) => c.mode == ConversationMode.ai).length,
    questions: questions,
    oldestQuestionCustomer: first == null ? null : customers[byId[first.conversationId]?.customerId],
    toValidate: orders.where((o) => o.status == OrderStatus.toValidate).toList(),
    openRequests: requests.where((h) => !h.done).toList(),
    activity: activity.take(5).toList(),
    ledger: ledger,
    stats: stats,
    learnedCount: learned.length,
    ordersToday: ledger.today.orders + fresh.length,
    revenueToday: stats.revenueToday.value.toInt() + fresh.fold(0, (sum, o) => sum + o.total),
  );
});

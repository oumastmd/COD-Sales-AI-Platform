import '../../core/value_controller.dart';
import '../../data/models/stats.dart';

/// The day picked on the bar chart (`selDay`): the last one, today, until the seller taps another.
final selectedCostDayProvider = valueProvider<int>(29);

/// The month so far, from the 30 days of costs (`rvTrack`): what it came to, against the budget, and where it comes from.
class CostsSummary {
  const CostsSummary({
    required this.month,
    required this.budget,
    required this.alertPercent,
    required this.daysElapsed,
    required this.daysInMonth,
    required this.orders,
    required this.conversations,
    required this.whatsapp,
    required this.ai,
    required this.hosting,
  });

  factory CostsSummary.of(CostLedger ledger, ShopStats stats) {
    final days = ledger.monthDays;
    double sum(double Function(DayStats d) pick) => days.fold(0.0, (total, d) => total + pick(d));
    final today = ledger.today.date;
    return CostsSummary(
      month: ledger.monthTotal,
      budget: stats.monthlyBudget,
      alertPercent: stats.budgetAlertPercent,
      daysElapsed: days.length,
      daysInMonth: DateTime.utc(today.year, today.month + 1, 0).day,
      orders: days.fold(0, (total, d) => total + d.orders),
      conversations: days.fold(0, (total, d) => total + d.conversations),
      whatsapp: sum((d) => d.whatsappCost),
      ai: sum((d) => d.aiCost),
      hosting: sum((d) => d.hostingCost),
    );
  }

  /// What the month cost so far, in dirhams, with what today's actions added.
  final double month;
  final int budget;
  final int alertPercent;
  final int daysElapsed;
  final int daysInMonth;
  final int orders;
  final int conversations;
  final double whatsapp;
  final double ai;
  final double hosting;

  int get percent => _ratio(month, budget.toDouble(), 100).round();
  bool get alerting => percent >= alertPercent;

  /// The month at the pace of the days so far.
  int get projection => _ratio(month, daysElapsed.toDouble(), daysInMonth.toDouble()).round();
  bool get projectionWithinBudget => projection <= budget;
  double get perOrder => _ratio(month, orders.toDouble(), 1);
  double get perConversation => _ratio(month, conversations.toDouble(), 1);

  /// A part of the month, in percent (`pct` of the split bars).
  int share(double part) => _ratio(part, month, 100).round();
}

/// `part / whole * scale`, and 0 while there is nothing yet (a new shop has no cost, no order, no day behind it).
double _ratio(double part, double whole, double scale) => whole == 0 ? 0 : part / whole * scale;

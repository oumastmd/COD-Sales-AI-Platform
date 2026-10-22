// Ported from COSTS in prototype/canvas/Main.dc.html, and from the fixed figures of its
// home, costs and statistics screens.
import '../../../core/clock.dart';
import '../../../core/deterministic.dart';
import '../../models/stats.dart';

/// 30 days of costs and activity, from 22/09 to today (21/10), drawn with [rnd] like COSTS.
List<DayStats> seedDays() {
  final today = DateTime.utc(referenceNow.year, referenceNow.month, referenceNow.day);
  double fixed2(double v) => double.parse(v.toStringAsFixed(2));
  return [
    for (var i = 0; i < 30; i++)
      () {
        final r1 = rnd(i + 1), r2 = rnd(i + 40), r3 = rnd(i + 90);
        final last = i == 29;
        final ai = last ? 6.1 : fixed2(9 + r1 * 4);
        final wa = last ? 15.2 : fixed2(24 + r2 * 14);
        return DayStats(
          date: today.subtract(Duration(days: 29 - i)),
          aiCost: ai,
          whatsappCost: wa,
          hostingCost: 3,
          total: fixed2(ai + wa + 3),
          conversations: last ? 61 : (88 + r3 * 30).round(),
          orders: last ? 14 : (24 + r1 * 10).round(),
          freePercent: (82 + r2 * 8).round(),
          firstResponseSeconds: (34 + r3 * 10).round(),
          autoPercent: (82 + r1 * 8).round(),
        );
      }(),
  ];
}

ShopStats seedShopStats() => const ShopStats(
  firstResponseSeconds: Kpi(38, -4),
  aiHandledPercent: Kpi(86, 2),
  conversionPercent: Kpi(31, 1),
  confirmationPercent: Kpi(92, 3),
  deliveryPercent: Kpi(88, -1),
  returnPercent: Kpi(6, -2),
  conversationsDeltaPercent: 9,
  ordersDeltaVsYesterday: 3,
  revenueToday: Kpi(2086, 12),
  freeSharePercent: 86,
  monthlyBudget: 1500,
  budgetAlertPercent: 80,
  blockedThisWeek: 3,
  blockedTopWordCount: 2,
  blockedTopWord: 'or massif',
  questionsAskedBefore: 11,
  voiceNotesTranscribed: 47,
  costPerOrderGoal: 2,
  lastReplySeconds: 12,
  aiUptimeHours: 3,
);

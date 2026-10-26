import 'package:cod_sales_app/data/models/stats.dart';
import 'package:cod_sales_app/features/costs/costs_state.dart';
import 'package:cod_sales_app/l10n/app_localizations_fr.dart';
import 'package:flutter_test/flutter_test.dart';

/// A shop that just started has no cost, no order and no day behind it: nothing may divide by zero or take the last of nothing.
void main() {
  final today = DateTime.utc(2026, 10, 24);
  DayStats zeroDay(DateTime date) =>
      DayStats(date: date, aiCost: 0, whatsappCost: 0, hostingCost: 0, total: 0, conversations: 0, orders: 0, freePercent: 0, firstResponseSeconds: 0, autoPercent: 0);
  ShopStats stats({int budget = 1500}) => ShopStats(
    firstResponseSeconds: const Kpi(0, 0),
    aiHandledPercent: const Kpi(0, 0),
    conversionPercent: const Kpi(0, 0),
    confirmationPercent: const Kpi(0, 0),
    deliveryPercent: const Kpi(0, 0),
    returnPercent: const Kpi(0, 0),
    conversationsDeltaPercent: 0,
    ordersDeltaVsYesterday: 0,
    revenueToday: const Kpi(0, 0),
    freeSharePercent: 0,
    monthlyBudget: budget,
    budgetAlertPercent: 80,
    blockedThisWeek: 0,
    blockedTopWordCount: 0,
    blockedTopWord: '',
    questionsAskedBefore: 0,
    voiceNotesTranscribed: 0,
    costPerOrderGoal: 2,
    lastReplySeconds: 0,
    aiUptimeHours: 0,
  );

  test('the cost summary of a day without cost is all zeros, with or without a budget', () {
    final ledger = CostLedger(days: [zeroDay(today)]);
    for (final budget in [1500, 0]) {
      final summary = CostsSummary.of(ledger, stats(budget: budget));
      expect([summary.percent, summary.projection, summary.share(0)], [0, 0, 0]);
      expect([summary.perOrder, summary.perConversation], [0, 0]);
    }
  });

  test('a zero count is « 0 pack », not « 1 pack » (in French zero shares the singular category with one)', () {
    final l = AppLocalizationsFr();
    expect(l.catalogPacksCount(0), '0 pack');
    expect(l.catalogPacksCount(1), '1 pack');
    expect(l.catalogPacksCount(3), '3 packs');
    expect(l.categoriesCount(0), '0 catégorie');
    expect(l.catalogActiveOffers(0), '0 offre active');
    expect(l.validationLeft(0), '0 restante');
  });
}

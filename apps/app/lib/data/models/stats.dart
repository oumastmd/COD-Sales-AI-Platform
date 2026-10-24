/// Costs and activity of one day (`COSTS` in the prototype).
class DayStats {
  const DayStats({
    required this.date,
    required this.aiCost,
    required this.whatsappCost,
    required this.hostingCost,
    required this.total,
    required this.conversations,
    required this.orders,
    required this.freePercent,
    required this.firstResponseSeconds,
    required this.autoPercent,
  });

  final DateTime date;

  /// Costs in dirhams.
  final double aiCost;
  final double whatsappCost;
  final double hostingCost;
  final double total;
  final int conversations;
  final int orders;

  /// Share of free WhatsApp messages (ad windows, customer-initiated).
  final int freePercent;
  final int firstResponseSeconds;

  /// Share of conversations handled by the AI alone.
  final int autoPercent;
}

/// The last 30 days of costs, plus what today's actions added (validation templates…).
class CostLedger {
  const CostLedger({required this.days, this.extraToday = 0});

  /// Oldest first; the last one is today.
  final List<DayStats> days;
  final double extraToday;

  DayStats get today => days.last;
  double get todayTotal => today.total + extraToday;

  /// The days of the current month (from the 1st), today included.
  List<DayStats> get monthDays => days.where((d) => d.date.month == today.date.month).toList();
  double get monthTotal => monthDays.fold(0.0, (sum, d) => sum + d.total) + extraToday;
}

/// A headline figure and its change over the previous period.
class Kpi {
  const Kpi(this.value, this.delta);

  final num value;
  final num delta;
}

/// Headline figures of « Accueil » and « Statistiques » (fixed values in the prototype).
class ShopStats {
  const ShopStats({
    required this.firstResponseSeconds,
    required this.aiHandledPercent,
    required this.conversionPercent,
    required this.confirmationPercent,
    required this.deliveryPercent,
    required this.returnPercent,
    required this.conversationsDeltaPercent,
    required this.ordersDeltaVsYesterday,
    required this.revenueToday,
    required this.freeSharePercent,
    required this.monthlyBudget,
    required this.budgetAlertPercent,
    required this.blockedThisWeek,
    required this.blockedTopWordCount,
    required this.blockedTopWord,
    required this.questionsAskedBefore,
    required this.voiceNotesTranscribed,
    required this.costPerOrderGoal,
    required this.lastReplySeconds,
    required this.aiUptimeHours,
  });

  final Kpi firstResponseSeconds;
  final Kpi aiHandledPercent;
  final Kpi conversionPercent;
  final Kpi confirmationPercent;
  final Kpi deliveryPercent;
  final Kpi returnPercent;
  final int conversationsDeltaPercent;
  final int ordersDeltaVsYesterday;

  /// Revenue of the seeded orders of today, in dirhams, and its change in percent.
  final Kpi revenueToday;
  final int freeSharePercent;
  final int monthlyBudget;
  final int budgetAlertPercent;
  final int blockedThisWeek;
  final int blockedTopWordCount;
  final String blockedTopWord;

  /// Questions asked to the seller this period, before the open ones.
  final int questionsAskedBefore;
  final int voiceNotesTranscribed;
  final int costPerOrderGoal;
  final int lastReplySeconds;
  final int aiUptimeHours;

  /// The same figures with another monthly budget and alert threshold.
  ShopStats withBudget(int budget, int alertPercent) => ShopStats(
    firstResponseSeconds: firstResponseSeconds,
    aiHandledPercent: aiHandledPercent,
    conversionPercent: conversionPercent,
    confirmationPercent: confirmationPercent,
    deliveryPercent: deliveryPercent,
    returnPercent: returnPercent,
    conversationsDeltaPercent: conversationsDeltaPercent,
    ordersDeltaVsYesterday: ordersDeltaVsYesterday,
    revenueToday: revenueToday,
    freeSharePercent: freeSharePercent,
    monthlyBudget: budget,
    budgetAlertPercent: alertPercent,
    blockedThisWeek: blockedThisWeek,
    blockedTopWordCount: blockedTopWordCount,
    blockedTopWord: blockedTopWord,
    questionsAskedBefore: questionsAskedBefore,
    voiceNotesTranscribed: voiceNotesTranscribed,
    costPerOrderGoal: costPerOrderGoal,
    lastReplySeconds: lastReplySeconds,
    aiUptimeHours: aiUptimeHours,
  );
}

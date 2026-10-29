import '../models/activity.dart';
import '../models/knowledge.dart';
import '../models/settings.dart';
import '../models/stats.dart';
import '../repositories/activity_repository.dart';
import '../repositories/knowledge_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/stats_repository.dart';
import 'supabase_customer_repository.dart';
import 'supabase_support.dart';

AiSettings settingsFromRows(String shopName, Row row) => AiSettings(
  shopName: shopName,
  storeKind: row['store_kind'] as String,
  storeProfile: row['store_profile'] as String,
  aiInstructions: row['ai_instructions'] as String,
  tone: parseEnum(AiTone.values, row['ai_tone'] as String),
  emojis: row['use_emojis'] as bool,
  quickReplies: row['quick_replies_enabled'] as bool? ?? true,
  quietHoursOn: row['quiet_hours_enabled'] as bool,
  quietStartHour: hourOf(row['quiet_start']),
  quietEndHour: hourOf(row['quiet_end']),
  fallbackMinutes: row['fallback_minutes'] as int,
  parcelOpeningAllowed: row['parcel_opening_allowed'] as bool,
  notifyQuestions: row['notify_questions'] as bool,
  notifyOrders: row['notify_orders'] as bool,
  notifyBudget: row['notify_budget'] as bool,
  notifyEveningRecap: row['notify_evening_recap'] as bool,
  monthlyBudget: asInt(row['monthly_budget_dh']),
  budgetAlertPercent: row['budget_alert_percent'] as int,
  negotiationMaxPercent: row['negotiation_max_percent'] as int,
  freeDeliveryFromDh: row['free_delivery_from_dh'] == null ? null : asInt(row['free_delivery_from_dh']),
  paused: row['ai_paused'] as bool,
);

class SupabaseSettingsRepository implements SettingsRepository {
  SupabaseSettingsRepository(this._scope);

  final ShopScope _scope;

  Future<AiSettings> _fetch() async {
    final shop = await _scope.client.from('shops').select('name').eq('id', _scope.shopId).single();
    final settings = await _scope.client.from('shop_settings').select().eq('shop_id', _scope.shopId).single();
    return settingsFromRows(shop['name'] as String, settings);
  }

  @override
  Stream<AiSettings> watchSettings() => watchQuery(_scope, ['shop_settings'], _fetch);

  /// The columns of `shop_settings` with the value of [settings] (the name is in `shops`).
  static Map<String, Object?> _columns(AiSettings settings) => {
    'store_kind': settings.storeKind.trim(),
    'store_profile': settings.storeProfile.trim(),
    'ai_instructions': settings.aiInstructions.trim(),
    'ai_tone': settings.tone.name,
    'use_emojis': settings.emojis,
    'quick_replies_enabled': settings.quickReplies,
    'ai_paused': settings.paused,
    'parcel_opening_allowed': settings.parcelOpeningAllowed,
    'quiet_hours_enabled': settings.quietHoursOn,
    'quiet_start': _hour(settings.quietStartHour),
    'quiet_end': _hour(settings.quietEndHour),
    'fallback_minutes': settings.fallbackMinutes,
    'notify_questions': settings.notifyQuestions,
    'notify_orders': settings.notifyOrders,
    'notify_budget': settings.notifyBudget,
    'notify_evening_recap': settings.notifyEveningRecap,
    'monthly_budget_dh': settings.monthlyBudget,
    'budget_alert_percent': settings.budgetAlertPercent,
    'negotiation_max_percent': settings.negotiationMaxPercent,
    'free_delivery_from_dh': settings.freeDeliveryFromDh,
  };

  /// Writes [after] over [before]: only what differs, the name first and `shop_settings` last (the table the stream follows,
  /// so the new name comes with it).
  Future<void> _write(AiSettings? before, AiSettings after) async {
    final nameChanged = before == null || before.shopName.trim() != after.shopName.trim();
    if (nameChanged) await _scope.client.from('shops').update({'name': after.shopName.trim()}).eq('id', _scope.shopId);
    final old = before == null ? const <String, Object?>{} : _columns(before);
    final changed = {for (final entry in _columns(after).entries) if (!old.containsKey(entry.key) || old[entry.key] != entry.value) entry.key: entry.value};
    // Written even when only the name changed (with a value it already has): the stream follows this table.
    if (changed.isNotEmpty || nameChanged) await _scope.client.from('shop_settings').update(changed.isEmpty ? {'ai_paused': after.paused} : changed).eq('shop_id', _scope.shopId);
  }

  @override
  Future<void> saveSettings(AiSettings settings) => _write(null, settings);

  /// One change at a time, in the order they were asked.
  Future<void> _queue = Future.value();

  @override
  Future<void> updateSettings(AiSettings Function(AiSettings settings) change) {
    final run = _queue.then((_) async {
      final current = await _fetch();
      await _write(current, change(current));
    });
    _queue = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  static String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';
}

LearnedAnswer learnedFromRow(Row row, DateTime now) {
  final source = row['source'] as Row?;
  final created = asTime(row['created_at']);
  return LearnedAnswer(
    id: row['id'] as String,
    question: row['question'] as String,
    answer: row['answer'] as String,
    sourceCustomer: source == null ? null : _shortName(source['name'] as String),
    date: created,
    uses: row['uses'] as int,
    isNew: isRecent(created, now),
  );
}

/// `Khadija Elalami` → `Khadija E.` (the same rule as [Customer.shortName]).
String _shortName(String name) => customerFromRow({'id': '', 'name': name, 'avatar_hue': 0}).shortName;

class SupabaseKnowledgeRepository implements KnowledgeRepository {
  SupabaseKnowledgeRepository(this._scope, this._now);

  final ShopScope _scope;
  final DateTime Function() _now;

  @override
  Stream<List<LearnedAnswer>> watchLearned() => watchQuery(_scope, ['knowledge_entries'], () async {
    final rows = await _scope.client
        .from('knowledge_entries')
        .select('id, question, answer, uses, created_at, source:customers(name)')
        .eq('active', true)
        .order('created_at', ascending: false)
        .order('id', ascending: true);
    final now = _now();
    return [for (final row in rows) learnedFromRow(row, now)];
  });

  @override
  Future<void> updateAnswer(String learnedId, String answer) async {
    await _scope.client.from('knowledge_entries').update({'answer': answer}).eq('id', learnedId);
  }

  /// An answer is never deleted: it is switched off, so the undo can switch it back on.
  @override
  Future<LearnedAnswer?> deleteAnswer(String learnedId) async {
    final row = await _scope.client
        .from('knowledge_entries')
        .select('id, question, answer, uses, created_at, source:customers(name)')
        .eq('id', learnedId)
        .eq('active', true)
        .maybeSingle();
    if (row == null) return null;
    await _scope.client.from('knowledge_entries').update({'active': false}).eq('id', learnedId);
    return learnedFromRow(row, _now());
  }

  @override
  Future<void> restoreAnswer(LearnedAnswer answer) async {
    await _scope.client.from('knowledge_entries').update({'active': true}).eq('id', answer.id);
  }

  Future<ShopRules> _fetchRules() async {
    final settings = await _scope.client.from('shop_settings').select('quality_sheet, return_policy').eq('shop_id', _scope.shopId).single();
    final banned = await _scope.client.from('banned_phrases').select('phrase').order('created_at', ascending: true).order('id', ascending: true);
    return ShopRules(
      quality: (settings['quality_sheet'] as String?) ?? '',
      banned: [for (final row in banned) row['phrase'] as String],
      returnPolicy: (settings['return_policy'] as String?) ?? '',
    );
  }

  @override
  Stream<ShopRules> watchRules() => watchQuery(_scope, ['shop_settings', 'banned_phrases'], _fetchRules);

  /// One change at a time, in the order they were asked.
  Future<void> _rulesQueue = Future.value();

  @override
  Future<void> updateRules(ShopRules Function(ShopRules rules) change) {
    final run = _rulesQueue.then((_) async => saveRules(change(await _fetchRules())));
    _rulesQueue = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  @override
  Future<void> saveRules(ShopRules rules) async {
    final current = await _scope.client.from('banned_phrases').select('id, phrase');
    String key(String phrase) => phrase.trim().toLowerCase();
    final wanted = {for (final phrase in rules.banned) key(phrase): phrase.trim()};
    final removed = [for (final row in current) if (!wanted.containsKey(key(row['phrase'] as String))) row['id'] as String];
    final known = {for (final row in current) key(row['phrase'] as String)};
    if (removed.isNotEmpty) await _scope.client.from('banned_phrases').delete().inFilter('id', removed);
    final added = [for (final entry in wanted.entries) if (!known.contains(entry.key)) {'shop_id': _scope.shopId, 'phrase': entry.value}];
    if (added.isNotEmpty) await _scope.client.from('banned_phrases').insert(added);
    // Written last: it is the table the rules stream follows with the phrases.
    await _scope.client.from('shop_settings').update({'quality_sheet': rules.quality, 'return_policy': rules.returnPolicy}).eq('shop_id', _scope.shopId);
  }
}

DayStats emptyDay(DateTime day) =>
    DayStats(date: day, aiCost: 0, whatsappCost: 0, hostingCost: 0, total: 0, conversations: 0, orders: 0, freePercent: 0, firstResponseSeconds: 0, autoPercent: 0);

DayStats dayFromRow(Row row) => DayStats(
  date: asDate(row['day']),
  aiCost: asDouble(row['ai_cost_dh']),
  whatsappCost: asDouble(row['whatsapp_cost_dh']),
  hostingCost: asDouble(row['hosting_cost_dh']),
  total: asDouble(row['total_cost_dh']),
  conversations: row['conversations'] as int,
  orders: row['orders'] as int,
  freePercent: (row['free_percent'] as int?) ?? 0,
  firstResponseSeconds: (row['first_response_seconds'] as int?) ?? 0,
  autoPercent: (row['auto_percent'] as int?) ?? 0,
);

ShopStats shopStatsFromRows(List<Row> metrics, Row settings) {
  final byName = {for (final row in metrics) row['metric'] as String: row};
  Row metric(String name) => byName[name] ?? const {'value': 0, 'delta': 0, 'label': ''};
  Kpi kpi(String name) => Kpi(metric(name)['value'] as num, (metric(name)['delta'] as num?) ?? 0);
  int value(String name) => asInt(metric(name)['value']);
  return ShopStats(
    firstResponseSeconds: kpi('first_response_seconds'),
    aiHandledPercent: kpi('ai_handled_percent'),
    conversionPercent: kpi('conversion_percent'),
    confirmationPercent: kpi('confirmation_percent'),
    deliveryPercent: kpi('delivery_percent'),
    returnPercent: kpi('return_percent'),
    conversationsDeltaPercent: value('conversations_delta_percent'),
    ordersDeltaVsYesterday: value('orders_delta_vs_yesterday'),
    revenueToday: kpi('revenue_today_dh'),
    freeSharePercent: value('free_share_percent'),
    monthlyBudget: asInt(settings['monthly_budget_dh']),
    budgetAlertPercent: settings['budget_alert_percent'] as int,
    blockedThisWeek: value('blocked_this_week'),
    blockedTopWordCount: value('blocked_top_word_count'),
    blockedTopWord: (metric('blocked_top_word_count')['label'] as String?) ?? '',
    questionsAskedBefore: value('questions_asked_before'),
    voiceNotesTranscribed: value('voice_notes_transcribed'),
    costPerOrderGoal: asInt(settings['cost_per_order_goal_dh']),
    lastReplySeconds: value('last_reply_seconds'),
    aiUptimeHours: value('ai_uptime_hours'),
  );
}

class SupabaseStatsRepository implements StatsRepository {
  SupabaseStatsRepository(this._scope, this._now);

  final ShopScope _scope;
  final DateTime Function() _now;

  /// The 30 days, or the whole month when it started earlier (the window of the cost screen).
  @override
  Stream<CostLedger> watchCosts() => watchQuery(_scope, ['daily_stats'], () async {
    final now = _now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final monthStart = DateTime.utc(now.year, now.month);
    final from = monthStart.isBefore(today.subtract(const Duration(days: 29))) ? monthStart : today.subtract(const Duration(days: 29));
    final rows = await _scope.client.from('daily_stats').select().gte('day', from.toIso8601String().substring(0, 10)).order('day', ascending: true);
    // One entry per day up to today, so a shop that just started (or a quiet day) still has its days at zero.
    final byDay = {for (final row in rows) (row['day'] as String).substring(0, 10): dayFromRow(row)};
    final days = <DayStats>[];
    for (var day = DateTime.utc(from.year, from.month, from.day); !day.isAfter(today); day = DateTime.utc(day.year, day.month, day.day + 1)) {
      days.add(byDay[day.toIso8601String().substring(0, 10)] ?? emptyDay(day));
    }
    return CostLedger(days: days);
  });

  @override
  Stream<ShopStats> watchShopStats() => watchQuery(_scope, ['shop_metrics', 'shop_settings'], () async {
    final metrics = await _scope.client.from('shop_metrics').select('metric, value, delta, label');
    final settings = await _scope.client
        .from('shop_settings')
        .select('monthly_budget_dh, budget_alert_percent, cost_per_order_goal_dh')
        .eq('shop_id', _scope.shopId)
        .single();
    return shopStatsFromRows(metrics, settings);
  });
}

Activity activityFromRow(Row row) {
  final order = row['order'] as Row?;
  final escalationId = row['escalation_id'] as String?;
  final conversationId = row['conversation_id'] as String?;
  final orderNumber = order == null ? null : order['number'] as int;
  final customerId = row['customer_id'] as String?;
  return Activity(
    kind: parseEnum(ActivityKind.values, row['kind'] as String),
    at: asTime(row['occurred_at']),
    target: escalationId != null
        ? EscalationTarget(escalationId)
        : conversationId != null
        ? ConversationTarget(conversationId)
        : OrderTarget(orderNumber!),
    customerId: customerId,
    orderId: orderNumber,
    amount: asIntOrNull(row['amount_dh']),
    word: row['word'] as String?,
    productId: row['product_id'] as String?,
    variantLabel: variantLabelOf(row['variant'] as Row?),
    remembered: row['remembered'] as bool,
  );
}

class SupabaseActivityRepository implements ActivityRepository {
  SupabaseActivityRepository(this._scope);

  final ShopScope _scope;

  @override
  Stream<List<Activity>> watchActivity() => watchQuery(_scope, ['activity_events'], () async {
    final rows = await _scope.client
        .from('activity_events')
        .select('kind, occurred_at, customer_id, conversation_id, escalation_id, product_id, amount_dh, word, remembered, order:orders(number), variant:variants(option1, option2)')
        .order('occurred_at', ascending: false)
        .limit(5);
    return [for (final row in rows) activityFromRow(row)];
  });
}

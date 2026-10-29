// Exports the initial state of the in-memory backend (MockStore) as JSON, so the real database is seeded with exactly the data the
// app starts with. A Node script turns the JSON into SQL.
//
//   cd apps/app && flutter test tool/export_demo_data.dart
//
// Writes ../../supabase/seed-data/demo-data.json (supabase/seed-data/demo-data.json from the repository root), only when its content
// changed. `flutter test` is needed because the seeds import Flutter packages through core/clock.dart, so `dart run` does not compile.
// The file lives in tool/, not test/: the normal `flutter test` does not run it.
//
// Format
//   * Pretty-printed with 2 spaces, UTF-8, one final newline. Keys come in the order written here, never sorted.
//   * Keys are the Dart field names in snake_case (`hasPhoto` becomes `has_photo`), plus the few listed below (`kind` of a message,
//     `target_type` and `target_id` of an activity line). A null field is written as null, not omitted.
//   * DateTime: `toUtc().toIso8601String()`. The app keeps the shop's wall-clock time as UTC (core/clock.dart): the Z is not a real
//     offset. Duration: whole seconds, in a key ending in `_seconds` (`video` becomes `video_seconds`). Enums: their Dart `name`.
//     Ids as in the app (`c1`, `p1`, 1045). Decimals are the app's doubles as they are (`1.6800000000000002`): round them when loading.
//   * Lists keep the order of the store: conversations by last activity (latest first), orders and activity newest first.
//   * Top level: _meta, settings, rules, categories, products (with variants), packs, offers, ads, cities, couriers, customers, orders (with items
//     and events), conversations (with messages), escalations (with suggestions), human_requests, learned_answers, costs (the
//     ledger: extra_today and the 30 days), shop_stats, activity.
//   * Packs and cities have no id in the app: their name identifies them. Customers' `city` and couriers' `cities` are names that
//     may not be in `cities` (Tiznit, Inezgane). `learned_answers[].source_customer` is a short name (`Hind B.`), not an id.
//   * A message has the same keys whatever its `kind` (text, voice, image, recap, system); a key its kind does not have is null:
//       text   status, text, why, relayed, original, template
//       voice  duration_seconds, transcript
//       image  status, why, product_id, variant_label, caption
//       recap  status, why, lines [{label, amount}], total, address, question
//       system event, ad_id, reason, order_id, order_status, word, request_kind
//   * An activity line points to its screen with `target_type` (conversation, escalation or order) and `target_id`.
import 'dart:convert';
import 'dart:io';

import 'package:cod_sales_app/core/clock.dart';
import 'package:cod_sales_app/data/mock/mock_store.dart';
import 'package:cod_sales_app/data/models/activity.dart';
import 'package:cod_sales_app/data/models/ad.dart';
import 'package:cod_sales_app/data/models/city.dart';
import 'package:cod_sales_app/data/models/conversation.dart';
import 'package:cod_sales_app/data/models/courier.dart';
import 'package:cod_sales_app/data/models/customer.dart';
import 'package:cod_sales_app/data/models/escalation.dart';
import 'package:cod_sales_app/data/models/knowledge.dart';
import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/models/offer.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/models/product.dart';
import 'package:cod_sales_app/data/models/settings.dart';
import 'package:cod_sales_app/data/models/stats.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter_test/flutter_test.dart';

/// Relative to apps/app, the working directory of `flutter test`.
const _outputPath = '../../supabase/seed-data/demo-data.json';

typedef _Json = Map<String, Object?>;

void main() {
  test('exports the initial state of the MockStore', () async {
    expect(
      File('pubspec.yaml').existsSync() && Directory('../../supabase').existsSync(),
      isTrue,
      reason: 'run it from apps/app, next to pubspec.yaml: flutter test tool/export_demo_data.dart',
    );

    // Two fresh stores must give the same text: nothing in the export may depend on time, randomness or the machine.
    final json = await _build();
    expect(await _build(), json, reason: 'building the JSON twice must give the same text');

    final data = jsonDecode(json) as Map<String, dynamic>;
    _expectOneShapePerList(r'$', data);
    _expectCounts(data);

    final file = File(_outputPath);
    final bytes = utf8.encode(json);
    final unchanged = file.existsSync() && listEquals(file.readAsBytesSync(), bytes);
    if (!unchanged) {
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes);
    }
    expect(listEquals(file.readAsBytesSync(), bytes), isTrue, reason: '$_outputPath must hold the exported JSON');
    final counts = (data['_meta'] as Map<String, dynamic>)['counts'];
    debugPrint('${file.resolveSymbolicLinksSync()} ${unchanged ? 'unchanged' : 'written'} (${bytes.length} bytes)');
    debugPrint('counts: ${jsonEncode(counts)}');
  });
}

/// A fresh store (the initial state of the app) as pretty-printed JSON.
Future<String> _build() async {
  final store = MockStore();
  try {
    return '${const JsonEncoder.withIndent('  ').convert(_export(store))}\n';
  } finally {
    await store.dispose();
  }
}

_Json _export(MockStore s) => {
  '_meta': {
    'reference_time': _time(referenceNow),
    'note': 'generated by apps/app/tool/export_demo_data.dart, do not edit',
    'times': 'Wall-clock time of the shop written with a Z suffix (see core/clock.dart): the Z is not a real UTC offset.',
    'counts': _counts(s),
  },
  'settings': _settings(s.settings.value),
  'rules': _rules(s.rules.value),
  'categories': [for (final c in s.categories.value) _category(c)],
  'products': [for (final p in s.products.value) _product(p)],
  'packs': [for (final p in s.packs.value) _pack(p)],
  'offers': [for (final o in s.offers.value) _offer(o)],
  'ads': [for (final a in s.ads.value) _ad(a)],
  'cities': [for (final c in s.cities.value) _city(c)],
  'couriers': [for (final c in s.couriers.value) _courier(c)],
  'customers': [for (final c in s.customers.value) _customer(c)],
  'orders': [for (final o in s.orders.value) _order(o)],
  'conversations': [for (final c in s.conversations.value) _conversation(c)],
  'escalations': [for (final e in s.escalations.value) _escalation(e)],
  'human_requests': [for (final h in s.humanRequests.value) _humanRequest(h)],
  'learned_answers': [for (final l in s.learned.value) _learned(l)],
  'costs': _costs(s.costs.value),
  'shop_stats': _shopStats(s.shopStats.value),
  'activity': [for (final a in s.activity.value) _activity(a)],
};

/// Rows per collection, nested ones included, to compare with the tables once the data is loaded.
_Json _counts(MockStore s) {
  int sum<T>(List<T> items, int Function(T item) count) => items.fold(0, (n, item) => n + count(item));
  return {
    'categories': s.categories.value.length,
    'products': s.products.value.length,
    'variants': sum(s.products.value, (p) => p.variants.length),
    'packs': s.packs.value.length,
    'offers': s.offers.value.length,
    'ads': s.ads.value.length,
    'cities': s.cities.value.length,
    'couriers': s.couriers.value.length,
    'customers': s.customers.value.length,
    'orders': s.orders.value.length,
    'order_items': sum(s.orders.value, (o) => o.items.length),
    'order_events': sum(s.orders.value, (o) => o.events.length),
    'conversations': s.conversations.value.length,
    'messages': sum(s.conversations.value, (c) => c.messages.length),
    'escalations': s.escalations.value.length,
    'suggestions': sum(s.escalations.value, (e) => e.suggestions.length),
    'human_requests': s.humanRequests.value.length,
    'learned_answers': s.learned.value.length,
    'banned_phrases': s.rules.value.banned.length,
    'cost_days': s.costs.value.days.length,
    'activity': s.activity.value.length,
  };
}

/// ISO-8601 in UTC. The seeds only build UTC dates: a local one would make the file depend on the time zone of the machine.
String _time(DateTime t) {
  if (!t.isUtc) throw StateError('Local DateTime $t: the export would depend on the time zone of this machine');
  return t.toUtc().toIso8601String();
}

String? _timeOrNull(DateTime? t) => t == null ? null : _time(t);

/// Whole seconds; a fraction of a second would be lost, so it is refused.
int? _seconds(Duration? d) {
  if (d == null) return null;
  if (d.inMicroseconds % Duration.microsecondsPerSecond != 0) throw StateError('Duration $d is not a whole number of seconds');
  return d.inSeconds;
}

_Json _settings(AiSettings s) => {
  'shop_name': s.shopName,
  'store_kind': s.storeKind,
  'store_profile': s.storeProfile,
  'ai_instructions': s.aiInstructions,
  'tone': s.tone.name,
  'emojis': s.emojis,
  'quiet_hours_on': s.quietHoursOn,
  'quiet_start_hour': s.quietStartHour,
  'quiet_end_hour': s.quietEndHour,
  'fallback_minutes': s.fallbackMinutes,
  'parcel_opening_allowed': s.parcelOpeningAllowed,
  'notify_questions': s.notifyQuestions,
  'notify_orders': s.notifyOrders,
  'notify_budget': s.notifyBudget,
  'notify_evening_recap': s.notifyEveningRecap,
  'paused': s.paused,
};

_Json _rules(ShopRules r) => {'quality': r.quality, 'banned': r.banned, 'return_policy': r.returnPolicy};

_Json _product(Product p) => {
  'id': p.id,
  'name': p.name,
  'category': p.categoryId,
  'option_names': p.optionNames,
  'price': p.price,
  'best_seller': p.bestSeller,
  'description': p.description,
  'alt_names': p.altNames,
  'points': p.points,
  'video_seconds': _seconds(p.video),
  'variants': [for (final v in p.variants) _variant(v)],
};

_Json _category(Category c) => {'id': c.id, 'name': c.name, 'description': c.description, 'active': c.active, 'sort_order': c.sortOrder};

_Json _variant(Variant v) => {'id': v.id, 'options': v.options, 'stock': v.stock, 'has_photo': v.hasPhoto};

_Json _pack(Pack p) => {
  'name': p.name,
  'composition': p.composition,
  'price': p.price,
  'separate_price': p.separatePrice,
  'sold_this_month': p.soldThisMonth,
  'masculine_name': p.masculineName,
  'is_new': p.isNew,
};

_Json _offer(Offer o) => {
  'id': o.id,
  'name': o.name,
  'from': _time(o.from),
  'to': _time(o.to),
  'active': o.active,
  'kind': o.kind.name,
};

_Json _ad(Ad a) => {
  'id': a.id,
  'name': a.name,
  'network': a.network.name,
  'format': a.format.name,
  'date': _time(a.date),
  'product_id': a.productId,
  'variant_label': a.variantLabel,
};

_Json _city(City c) => {
  'name': c.name,
  'alt_names': c.altNames,
  'fee': c.fee,
  'delivery_hours': c.deliveryHours,
  'served': c.served,
  'is_new': c.isNew,
};

_Json _courier(Courier c) => {
  'id': c.id,
  'name': c.name,
  'contact': c.contact,
  'phone': c.phone,
  'cities': c.cities,
  'active': c.active,
};

_Json _customer(Customer c) => {'id': c.id, 'name': c.name, 'city': c.city, 'phone': c.phone, 'avatar_hue': c.avatarHue};

_Json _order(Order o) => {
  'id': o.id,
  'customer_id': o.customerId,
  'status': o.status.name,
  'created_at': _time(o.createdAt),
  'ad_id': o.adId,
  'courier_id': o.courierId,
  'note': o.note,
  'address': o.address,
  'fee': o.fee,
  'total': o.total,
  'ai_cost': o.aiCost,
  'items': [for (final i in o.items) _orderItem(i)],
  'events': [for (final e in o.events) _orderEvent(e)],
};

_Json _orderItem(OrderItem i) => {'product_id': i.productId, 'variant_label': i.variantLabel, 'quantity': i.quantity};

_Json _orderEvent(OrderEvent e) => {
  'actor': e.actor.name,
  'kind': e.kind.name,
  'at': _time(e.at),
  'courier_id': e.courierId,
  'amount': e.amount,
  'status': e.status?.name,
  'note': e.note,
};

_Json _conversation(Conversation c) => {
  'id': c.id,
  'customer_id': c.customerId,
  'mode': c.mode.name,
  'unread': c.unread,
  'ad_id': c.adId,
  'language': c.language.name,
  'order_id': c.orderId,
  'cost': c.cost,
  'free_until': _timeOrNull(c.freeUntil),
  'last_activity_at': _time(c.lastActivityAt),
  'messages': [for (final m in c.messages) _message(m)],
};

/// The switch has no default: a new kind of message does not compile until it is exported.
_Json _message(Message m) => switch (m) {
  TextMessage() => _messageRow(
    m,
    'text',
    status: m.status,
    text: m.text,
    why: m.why,
    relayed: m.relayed,
    original: m.original,
    template: m.template,
  ),
  VoiceMessage() => _messageRow(m, 'voice', durationSeconds: _seconds(m.duration), transcript: m.transcript),
  ImageMessage() => _messageRow(m, 'image', status: m.status, why: m.why, productId: m.productId, variantLabel: m.variantLabel, caption: m.caption),
  RecapMessage() => _messageRow(
    m,
    'recap',
    status: m.status,
    why: m.why,
    lines: m.lines,
    total: m.total,
    address: m.address,
    question: m.question,
  ),
  // The demo has no clickable menus (they are built by the server from the real catalog).
  ChoicesMessage() => throw UnsupportedError('clickable menus are not part of the demo data'),
  SystemMessage() => _messageRow(
    m,
    'system',
    event: m.event,
    adId: m.adId,
    reason: m.reason,
    orderId: m.orderId,
    orderStatus: m.orderStatus,
    word: m.word,
    requestKind: m.requestKind,
  ),
};

/// All the keys of a message, whatever its kind: the ones the kind does not give stay null.
_Json _messageRow(
  Message m,
  String kind, {
  DeliveryStatus? status,
  String? text,
  List<String>? why,
  bool? relayed,
  String? original,
  bool? template,
  int? durationSeconds,
  String? transcript,
  String? productId,
  String? variantLabel,
  String? caption,
  List<RecapLine>? lines,
  String? total,
  String? address,
  String? question,
  SystemEvent? event,
  String? adId,
  EscalationReason? reason,
  int? orderId,
  OrderStatus? orderStatus,
  String? word,
  HumanRequestKind? requestKind,
}) => {
  'id': m.id,
  'kind': kind,
  'sender': m.sender.name,
  'at': _time(m.at),
  'status': status?.name,
  'text': text,
  'why': why,
  'relayed': relayed,
  'original': original,
  'template': template,
  'duration_seconds': durationSeconds,
  'transcript': transcript,
  'product_id': productId,
  'variant_label': variantLabel,
  'caption': caption,
  'lines': lines == null ? null : [for (final l in lines) _recapLine(l)],
  'total': total,
  'address': address,
  'question': question,
  'event': event?.name,
  'ad_id': adId,
  'reason': reason?.name,
  'order_id': orderId,
  'order_status': orderStatus?.name,
  'word': word,
  'request_kind': requestKind?.name,
};

_Json _recapLine(RecapLine l) => {'label': l.label, 'amount': l.amount};

_Json _escalation(Escalation e) => {
  'id': e.id,
  'conversation_id': e.conversationId,
  'reason': e.reason.name,
  'at': _time(e.at),
  'question': e.question,
  'question_fr': e.questionFr,
  'summary': e.summary,
  'question_ar': e.questionAr,
  'summary_ar': e.summaryAr,
  'scope': e.scope.name,
  'city': e.city,
  'blocked_draft': e.blockedDraft == null ? null : _blockedDraft(e.blockedDraft!),
  'suggestions': [for (final s in e.suggestions) {'text': s.text, 'adapted': s.adapted}],
};

_Json _blockedDraft(BlockedDraft d) => {'before': d.before, 'word': d.word, 'after': d.after};

_Json _humanRequest(HumanRequest h) => {
  'id': h.id,
  'conversation_id': h.conversationId,
  'kind': h.kind.name,
  'order_id': h.orderId,
  'since': _time(h.since),
  'summary': h.summary,
  'summary_ar': h.summaryAr,
  'ai_said': h.aiSaid,
  'done': h.done,
};

_Json _learned(LearnedAnswer l) => {
  'id': l.id,
  'question': l.question,
  'answer': l.answer,
  'source_customer': l.sourceCustomer,
  'date': _time(l.date),
  'uses': l.uses,
  'is_new': l.isNew,
};

_Json _costs(CostLedger l) => {'extra_today': l.extraToday, 'days': [for (final d in l.days) _day(d)]};

_Json _day(DayStats d) => {
  'date': _time(d.date),
  'ai_cost': d.aiCost,
  'whatsapp_cost': d.whatsappCost,
  'hosting_cost': d.hostingCost,
  'total': d.total,
  'conversations': d.conversations,
  'orders': d.orders,
  'free_percent': d.freePercent,
  'first_response_seconds': d.firstResponseSeconds,
  'auto_percent': d.autoPercent,
};

_Json _shopStats(ShopStats s) => {
  'first_response_seconds': _kpi(s.firstResponseSeconds),
  'ai_handled_percent': _kpi(s.aiHandledPercent),
  'conversion_percent': _kpi(s.conversionPercent),
  'confirmation_percent': _kpi(s.confirmationPercent),
  'delivery_percent': _kpi(s.deliveryPercent),
  'return_percent': _kpi(s.returnPercent),
  'conversations_delta_percent': s.conversationsDeltaPercent,
  'orders_delta_vs_yesterday': s.ordersDeltaVsYesterday,
  'revenue_today': _kpi(s.revenueToday),
  'free_share_percent': s.freeSharePercent,
  'monthly_budget': s.monthlyBudget,
  'budget_alert_percent': s.budgetAlertPercent,
  'blocked_this_week': s.blockedThisWeek,
  'blocked_top_word_count': s.blockedTopWordCount,
  'blocked_top_word': s.blockedTopWord,
  'questions_asked_before': s.questionsAskedBefore,
  'voice_notes_transcribed': s.voiceNotesTranscribed,
  'cost_per_order_goal': s.costPerOrderGoal,
  'last_reply_seconds': s.lastReplySeconds,
  'ai_uptime_hours': s.aiUptimeHours,
};

_Json _kpi(Kpi k) => {'value': k.value, 'delta': k.delta};

_Json _activity(Activity a) {
  final (targetType, targetId) = _target(a.target);
  return {
    'kind': a.kind.name,
    'at': _time(a.at),
    'target_type': targetType,
    'target_id': targetId,
    'customer_id': a.customerId,
    'order_id': a.orderId,
    'amount': a.amount,
    'word': a.word,
    'product_id': a.productId,
    'variant_label': a.variantLabel,
    'remembered': a.remembered,
  };
}

/// The id keeps the type it has in the app: a string for a conversation or a question, a number for an order.
(String, Object) _target(NavTarget t) => switch (t) {
  ConversationTarget(:final conversationId) => ('conversation', conversationId),
  EscalationTarget(:final escalationId) => ('escalation', escalationId),
  OrderTarget(:final orderId) => ('order', orderId),
};

/// Every object of a list has the same keys, in the same order, at any depth: the shape of the file is uniform.
void _expectOneShapePerList(String path, Object? node) {
  if (node is Map<String, dynamic>) {
    for (final MapEntry(:key, :value) in node.entries) {
      _expectOneShapePerList('$path.$key', value);
    }
  } else if (node is List<dynamic>) {
    final shapes = <String>{
      for (final item in node)
        if (item is Map<String, dynamic>) item.keys.join(', '),
    };
    expect(shapes.length, lessThanOrEqualTo(1), reason: '$path: objects with different keys: $shapes');
    for (final item in node) {
      _expectOneShapePerList('$path[]', item);
    }
  }
}

/// `_meta.counts` against the collections as they are in the JSON (not as they are in the store).
void _expectCounts(Map<String, dynamic> data) {
  List<dynamic> list(String key) => data[key] as List<dynamic>;
  int inside(List<dynamic> items, String key) =>
      items.fold(0, (n, item) => n + ((item as Map<String, dynamic>)[key] as List<dynamic>).length);
  final meta = data['_meta'] as Map<String, dynamic>;
  expect(meta['counts'], {
    'categories': list('categories').length,
    'products': list('products').length,
    'variants': inside(list('products'), 'variants'),
    'packs': list('packs').length,
    'offers': list('offers').length,
    'ads': list('ads').length,
    'cities': list('cities').length,
    'couriers': list('couriers').length,
    'customers': list('customers').length,
    'orders': list('orders').length,
    'order_items': inside(list('orders'), 'items'),
    'order_events': inside(list('orders'), 'events'),
    'conversations': list('conversations').length,
    'messages': inside(list('conversations'), 'messages'),
    'escalations': list('escalations').length,
    'suggestions': inside(list('escalations'), 'suggestions'),
    'human_requests': list('human_requests').length,
    'learned_answers': list('learned_answers').length,
    'banned_phrases': ((data['rules'] as Map<String, dynamic>)['banned'] as List<dynamic>).length,
    'cost_days': ((data['costs'] as Map<String, dynamic>)['days'] as List<dynamic>).length,
    'activity': list('activity').length,
  });
  expect(meta['reference_time'], _time(referenceNow));
}

// The Supabase repositories read the local database (loaded with the demo data) and must give the screens exactly what
// the in-memory repositories give: same values, same order. Ids differ (uuid against `k1`, `p1`…) so references are
// compared through the names they point to.
//
// Needs `npx supabase start` and `npx supabase db reset`; skipped when the local stack is not running.
import 'dart:async';
import 'dart:io';

import 'package:cod_sales_app/app/config.dart';
import 'package:cod_sales_app/core/clock.dart';
import 'package:cod_sales_app/data/mock/mock_catalog_repository.dart';
import 'package:cod_sales_app/data/mock/mock_conversation_repository.dart';
import 'package:cod_sales_app/data/mock/mock_escalation_repository.dart';
import 'package:cod_sales_app/data/mock/mock_order_repository.dart';
import 'package:cod_sales_app/data/mock/mock_shop_repositories.dart';
import 'package:cod_sales_app/data/mock/mock_store.dart';
import 'package:cod_sales_app/data/models/activity.dart';
import 'package:cod_sales_app/data/models/escalation.dart';
import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/supabase/supabase_catalog_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_conversation_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_customer_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_escalation_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_order_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_places_repositories.dart';
import 'package:cod_sales_app/data/supabase/supabase_shop_repositories.dart';
import 'package:cod_sales_app/data/supabase/supabase_support.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

late SupabaseClient client;
late ShopScope scope;
late MockStore store;
bool reachable = false;

DateTime now() => referenceNow;

Future<T> firstOf<T>(Stream<T> stream) => stream.first.timeout(const Duration(seconds: 15));

/// Compares two lists item by item and says which item differs.
void expectSame(String label, List<Object?> live, List<Object?> mock) {
  expect(live.length, mock.length, reason: '$label: number of items');
  for (var i = 0; i < mock.length; i++) {
    expect(live[i], mock[i], reason: '$label #$i');
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    try {
      final socket = await Socket.connect('127.0.0.1', 54321, timeout: const Duration(seconds: 1));
      await socket.close();
      reachable = true;
    } on Object {
      return;
    }
    final config = AppConfig.fromEnvironment();
    client = SupabaseClient(config.supabaseUrl, config.supabasePublishableKey);
    await client.auth.signInWithPassword(email: 'salma@boutique.ma', password: 'motdepasse');
    final member = await client.from('shop_members').select('shop_id').eq('user_id', client.auth.currentUser!.id).single();
    scope = ShopScope(client: client, shopId: member['shop_id'] as String);
    store = MockStore(now: now);
  });

  tearDownAll(() async {
    if (!reachable) return;
    await client.dispose();
    await store.dispose();
  });

  void parity(String name, Future<void> Function() body) => test(name, () async {
    if (!reachable) {
      markTestSkipped('local Supabase is not running');
      return;
    }
    await body();
  });

  // Names behind the ids, on both sides.
  Future<Map<String, String>> liveNames(String table) async => {for (final row in await client.from(table).select('id, name')) row['id'] as String: row['name'] as String};

  parity('customers', () async {
    final live = await firstOf(SupabaseCustomerRepository(scope).watchCustomers());
    final mock = await firstOf(MockCustomerRepository(store).watchCustomers());
    List<List<Object?>> shape(List<dynamic> list) => [for (final c in list) <Object?>[c.name, c.city, c.phone, c.avatarHue]]..sort((a, b) => '${a[0]}'.compareTo('${b[0]}'));
    expectSame('customers', shape(live), shape(mock));
  });

  parity('cities and couriers', () async {
    final cities = await firstOf(SupabaseCityRepository(scope, now).watchCities());
    final mockCities = await firstOf(MockCityRepository(store).watchCities());
    expectSame('cities', [for (final c in cities) [c.name, c.altNames, c.fee, c.deliveryHours, c.served]], [for (final c in mockCities) [c.name, c.altNames, c.fee, c.deliveryHours, c.served]]);
    final couriers = await firstOf(SupabaseCourierRepository(scope).watchCouriers());
    final mockCouriers = await firstOf(MockCourierRepository(store).watchCouriers());
    expectSame('couriers', [for (final c in couriers) [c.name, c.contact, c.phone, c.cities, c.active]], [for (final c in mockCouriers) [c.name, c.contact, c.phone, c.cities, c.active]]);
  });

  parity('catalog: jewels, packs, offers and ads', () async {
    final live = SupabaseCatalogRepository(scope, now);
    final mock = MockCatalogRepository(store);
    final products = await firstOf(live.watchProducts());
    final mockProducts = await firstOf(mock.watchProducts());
    List<Object?> product(dynamic p) => [
      p.name, p.category, p.price, p.bestSeller, p.description, p.altNames, p.points, p.video, p.metals,
      [for (final v in p.variants) [v.metal, v.size, v.stock, v.hasPhoto]],
    ];
    expectSame('products', [for (final p in products) product(p)], [for (final p in mockProducts) product(p)]);

    final packs = await firstOf(live.watchPacks());
    final mockPacks = await firstOf(mock.watchPacks());
    List<Object?> pack(dynamic p) => [p.name, p.composition, p.price, p.separatePrice, p.soldThisMonth, p.masculineName, p.category];
    expectSame('packs', [for (final p in packs) pack(p)], [for (final p in mockPacks) pack(p)]);

    final offers = await firstOf(live.watchOffers());
    final mockOffers = await firstOf(mock.watchOffers());
    List<Object?> offer(dynamic o) => [o.name, o.from, o.to, o.active, o.kind];
    expectSame('offers', [for (final o in offers) offer(o)], [for (final o in mockOffers) offer(o)]);

    final productNames = await liveNames('products');
    final mockProductNames = {for (final p in mockProducts) p.id: p.name};
    final ads = await firstOf(live.watchAds());
    final mockAds = await firstOf(mock.watchAds());
    expectSame(
      'ads',
      [for (final a in ads) [a.name, a.network, a.format, a.date, productNames[a.productId], a.metal]],
      [for (final a in mockAds) [a.name, a.network, a.format, a.date, mockProductNames[a.productId], a.metal]],
    );
  });

  parity('settings, rules, learned answers', () async {
    final settings = await firstOf(SupabaseSettingsRepository(scope).watchSettings());
    final mockSettings = await firstOf(MockSettingsRepository(store).watchSettings());
    List<Object?> setting(dynamic s) => [s.shopName, s.tone, s.emojis, s.quietHoursOn, s.quietStartHour, s.quietEndHour, s.fallbackMinutes, s.parcelOpeningAllowed, s.notifyQuestions, s.notifyOrders, s.notifyBudget, s.notifyEveningRecap, s.paused];
    expect(setting(settings), setting(mockSettings));

    final knowledge = SupabaseKnowledgeRepository(scope, now);
    final rules = await firstOf(knowledge.watchRules());
    final mockRules = await firstOf(MockKnowledgeRepository(store).watchRules());
    expect([rules.quality, rules.banned, rules.returnPolicy], [mockRules.quality, mockRules.banned, mockRules.returnPolicy]);

    final learned = await firstOf(knowledge.watchLearned());
    final mockLearned = await firstOf(MockKnowledgeRepository(store).watchLearned());
    List<Object?> answer(dynamic a) => <Object?>[a.question, a.answer, a.sourceCustomer, a.date, a.uses];
    // The database lists the newest first, as the interface says; the in-memory seed keeps the prototype's order (oldest first).
    int newestFirst(Object? a, Object? b) => ((b! as List)[3] as DateTime).compareTo((a! as List)[3] as DateTime);
    expectSame('learned', [for (final a in learned) answer(a)], [for (final a in mockLearned) answer(a)]..sort(newestFirst));
  });

  parity('costs, figures and activity', () async {
    final stats = SupabaseStatsRepository(scope, now);
    final costs = await firstOf(stats.watchCosts());
    final mockCosts = await firstOf(MockStatsRepository(store).watchCosts());
    List<Object?> day(dynamic d) => [d.date, d.aiCost, d.whatsappCost, d.hostingCost, d.total, d.conversations, d.orders, d.freePercent, d.firstResponseSeconds, d.autoPercent];
    expectSame('cost days', [for (final d in costs.days) day(d)], [for (final d in mockCosts.days) day(d)]);

    final figures = await firstOf(stats.watchShopStats());
    final mockFigures = await firstOf(MockStatsRepository(store).watchShopStats());
    List<Object?> kpis(dynamic s) => [
      for (final k in [s.firstResponseSeconds, s.aiHandledPercent, s.conversionPercent, s.confirmationPercent, s.deliveryPercent, s.returnPercent, s.revenueToday]) [k.value, k.delta],
      s.conversationsDeltaPercent, s.ordersDeltaVsYesterday, s.freeSharePercent, s.monthlyBudget, s.budgetAlertPercent, s.blockedThisWeek,
      s.blockedTopWordCount, s.blockedTopWord, s.questionsAskedBefore, s.voiceNotesTranscribed, s.costPerOrderGoal, s.lastReplySeconds, s.aiUptimeHours,
    ];
    expect(kpis(figures), kpis(mockFigures));

    final customers = await firstOf(SupabaseCustomerRepository(scope).watchCustomers());
    final liveCustomerNames = {for (final c in customers) c.id: c.name};
    final mockCustomerNames = {for (final c in store.customers.value) c.id: c.name};
    final conversations = await firstOf(SupabaseConversationRepository(scope).watchConversations());
    final mockConversations = store.conversations.value;
    final liveConversationOwner = {for (final c in conversations) c.id: liveCustomerNames[c.customerId]};
    final mockConversationOwner = {for (final c in mockConversations) c.id: mockCustomerNames[c.customerId]};
    final productNames = await liveNames('products');
    final mockProductNames = {for (final p in store.products.value) p.id: p.name};

    String? target(NavTarget t, Map<String, String?> owner) => switch (t) {
      ConversationTarget(:final conversationId) => 'conversation:${owner[conversationId]}',
      EscalationTarget() => 'escalation',
      OrderTarget(:final orderId) => 'order:$orderId',
    };
    final activity = await firstOf(SupabaseActivityRepository(scope).watchActivity());
    final mockActivity = await firstOf(MockActivityRepository(store).watchActivity());
    expectSame(
      'activity',
      [for (final a in activity) [a.kind, a.at, target(a.target, liveConversationOwner), liveCustomerNames[a.customerId], a.orderId, a.amount, a.word, productNames[a.productId], a.metal, a.remembered]],
      [for (final a in mockActivity) [a.kind, a.at, target(a.target, mockConversationOwner), mockCustomerNames[a.customerId], a.orderId, a.amount, a.word, mockProductNames[a.productId], a.metal, a.remembered]],
    );
  });

  parity('orders', () async {
    final liveCustomers = {for (final c in await firstOf(SupabaseCustomerRepository(scope).watchCustomers())) c.id: c.name};
    final mockCustomers = {for (final c in store.customers.value) c.id: c.name};
    final liveCouriers = {for (final c in await firstOf(SupabaseCourierRepository(scope).watchCouriers())) c.id: c.name};
    final mockCouriers = {for (final c in store.couriers.value) c.id: c.name};
    final liveAds = {for (final a in await firstOf(SupabaseCatalogRepository(scope, now).watchAds())) a.id: a.name};
    final mockAds = {for (final a in store.ads.value) a.id: a.name};
    final liveProducts = await liveNames('products');
    final mockProducts = {for (final p in store.products.value) p.id: p.name};

    List<Object?> order(Order o, Map<String, String> customers, Map<String, String> couriers, Map<String, String> ads, Map<String, String> products) => [
      o.id, customers[o.customerId], o.status, o.createdAt, ads[o.adId], couriers[o.courierId], o.note, o.address, o.fee, o.total, double.parse(o.aiCost.toStringAsFixed(2)),
      [for (final i in o.items) [products[i.productId], i.metal, i.size, i.quantity]],
      [for (final e in o.events) [e.actor, e.kind, e.at, couriers[e.courierId], e.amount, e.status, e.note]],
    ];
    final orders = await firstOf(SupabaseOrderRepository(scope).watchOrders());
    final mockOrders = await firstOf(MockOrderRepository(store).watchOrders());
    expectSame(
      'orders',
      [for (final o in orders) order(o, liveCustomers, liveCouriers, liveAds, liveProducts)],
      [for (final o in mockOrders) order(o, mockCustomers, mockCouriers, mockAds, mockProducts)],
    );
  });

  parity('conversations and their messages', () async {
    final liveCustomers = {for (final c in await firstOf(SupabaseCustomerRepository(scope).watchCustomers())) c.id: c.name};
    final mockCustomers = {for (final c in store.customers.value) c.id: c.name};
    final liveAds = {for (final a in await firstOf(SupabaseCatalogRepository(scope, now).watchAds())) a.id: a.name};
    final mockAds = {for (final a in store.ads.value) a.id: a.name};
    final liveProducts = await liveNames('products');
    final mockProducts = {for (final p in store.products.value) p.id: p.name};

    Object? message(Message m, Map<String, String> ads, Map<String, String> products) => switch (m) {
      TextMessage() => ['text', m.id, m.sender, m.at, m.text, m.translation, m.why, m.status, m.relayed, m.original, m.template],
      VoiceMessage() => ['voice', m.id, m.at, m.duration, m.transcript, m.translation],
      ImageMessage() => ['image', m.id, m.at, products[m.productId], m.metal, m.caption, m.why, m.status],
      RecapMessage() => ['recap', m.id, m.at, [for (final l in m.lines) [l.label, l.amount]], m.total, m.address, m.question, m.why, m.status],
      SystemMessage() => ['system', m.id, m.at, m.event, ads[m.adId], m.reason, m.orderId, m.orderStatus, m.word, m.requestKind],
    };
    final conversations = await firstOf(SupabaseConversationRepository(scope).watchConversations());
    final mockConversations = await firstOf(MockConversationRepository(store).watchConversations());
    expectSame(
      'conversations',
      [for (final c in conversations) [liveCustomers[c.customerId], c.mode, c.unread, liveAds[c.adId], c.language, c.orderId, double.parse(c.cost.toStringAsFixed(2)), c.freeUntil, c.lastActivityAt, [for (final m in c.messages) message(m, liveAds, liveProducts)]]],
      [for (final c in mockConversations) [mockCustomers[c.customerId], c.mode, c.unread, mockAds[c.adId], c.language, c.orderId, double.parse(c.cost.toStringAsFixed(2)), c.freeUntil, c.lastActivityAt, [for (final m in c.messages) message(m, mockAds, mockProducts)]]],
    );

    // The questions and requests point to a conversation: compared through the customer it belongs to.
    final liveOwner = {for (final c in conversations) c.id: liveCustomers[c.customerId], Escalation.sandboxConversationId: 'sandbox'};
    final mockOwner = {for (final c in mockConversations) c.id: mockCustomers[c.customerId], Escalation.sandboxConversationId: 'sandbox'};
    final liveEscalations = SupabaseEscalationRepository(scope);
    final mockEscalations = MockEscalationRepository(store);
    List<Object?> question(Escalation e, Map<String, String?> owner) => [
      owner[e.conversationId], e.reason, e.at, e.question, e.translation, e.questionFr, e.summary,
      [for (final s in e.suggestions) [s.text, s.adapted]],
      e.scope, e.city, e.blockedDraft == null ? null : [e.blockedDraft!.before, e.blockedDraft!.word, e.blockedDraft!.after],
    ];
    expectSame(
      'questions',
      [for (final e in await firstOf(liveEscalations.watchEscalations())) question(e, liveOwner)],
      [for (final e in await firstOf(mockEscalations.watchEscalations())) question(e, mockOwner)],
    );
    List<Object?> request(HumanRequest r, Map<String, String?> owner) => [owner[r.conversationId], r.kind, r.orderId, r.since, r.summary, r.aiSaid, r.done];
    expectSame(
      'human requests',
      [for (final r in await firstOf(liveEscalations.watchHumanRequests())) request(r, liveOwner)],
      [for (final r in await firstOf(mockEscalations.watchHumanRequests())) request(r, mockOwner)],
    );
  });

  parity('a change in the database reaches the stream without reading again by hand', () async {
    final repository = SupabaseCityRepository(scope, now);
    final fees = <int>[];
    final seen = Completer<void>();
    final subscription = repository.watchCities().listen((cities) {
      fees.add(cities.firstWhere((c) => c.name == 'Agadir').fee);
      if (fees.length > 1 && !seen.isCompleted) seen.complete();
    });
    addTearDown(subscription.cancel);
    // Wait for the first value and for the subscription to be live before changing the row.
    await Future<void>.delayed(const Duration(seconds: 3));
    final original = fees.first;
    try {
      await client.from('cities').update({'fee_dh': original + 7}).eq('name', 'Agadir');
      await seen.future.timeout(const Duration(seconds: 15));
      expect(fees.last, original + 7);
    } finally {
      await client.from('cities').update({'fee_dh': original}).eq('name', 'Agadir');
    }
  });
}

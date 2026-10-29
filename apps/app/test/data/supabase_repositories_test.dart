// Reads: the Supabase repositories read the local database (loaded with the demo data) and must give the screens exactly what
// the in-memory repositories give: same values, same order. Ids differ (uuid against `k1`, `p1`…) so references are
// compared through the names they point to.
//
// Needs `npx supabase start` and `npx supabase db reset`; skipped when the local stack is not running.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:cod_sales_app/app/config.dart';
import 'package:cod_sales_app/core/clock.dart';
import 'package:cod_sales_app/data/api/api_client.dart';
import 'package:cod_sales_app/data/media/photo_picker.dart';
import 'package:cod_sales_app/data/mock/mock_catalog_repository.dart';
import 'package:cod_sales_app/data/mock/mock_conversation_repository.dart';
import 'package:cod_sales_app/data/mock/mock_escalation_repository.dart';
import 'package:cod_sales_app/data/mock/mock_order_repository.dart';
import 'package:cod_sales_app/data/mock/mock_shop_repositories.dart';
import 'package:cod_sales_app/data/mock/mock_store.dart';
import 'package:cod_sales_app/data/models/activity.dart';
import 'package:cod_sales_app/data/models/city.dart';
import 'package:cod_sales_app/data/models/escalation.dart';
import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/models/offer.dart';
import 'package:cod_sales_app/data/models/product.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/models/settings.dart';
import 'package:cod_sales_app/data/repositories/escalation_repository.dart';
import 'package:cod_sales_app/data/repositories/order_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_catalog_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_conversation_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_customer_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_escalation_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_order_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_places_repositories.dart';
import 'package:cod_sales_app/data/supabase/supabase_shop_repositories.dart';
import 'package:cod_sales_app/data/supabase/supabase_support.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

late SupabaseClient client;
late ShopScope scope;
late MockStore store;

/// Reads never call the API.
final noApi = ApiClient(baseUrl: 'http://api.invalid', accessToken: () => null);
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
    // The variants in the order they were made, in the demo and in the database.
    List<Object?> product(dynamic p) => [
      p.name, p.categoryName, p.optionNames, p.price, p.bestSeller, p.description, p.altNames, p.points, p.video,
      [for (final v in p.variants as List<Variant>) [v.label, v.stock, v.hasPhoto]],
    ];
    final categories = await firstOf(live.watchCategories());
    final mockCategories = await firstOf(mock.watchCategories());
    expectSame('categories', [for (final c in categories) [c.name, c.description, c.active, c.sortOrder]], [for (final c in mockCategories) [c.name, c.description, c.active, c.sortOrder]]);
    expectSame('products', [for (final p in products) product(p)], [for (final p in mockProducts) product(p)]);

    final packs = await firstOf(live.watchPacks());
    final mockPacks = await firstOf(mock.watchPacks());
    List<Object?> pack(dynamic p) => [p.name, p.composition, p.price, p.separatePrice, p.soldThisMonth, p.masculineName];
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
      [for (final a in ads) [a.name, a.network, a.format, a.date, productNames[a.productId], a.variantLabel]],
      [for (final a in mockAds) [a.name, a.network, a.format, a.date, mockProductNames[a.productId], a.variantLabel]],
    );
  });

  parity('settings, rules, learned answers', () async {
    final settings = await firstOf(SupabaseSettingsRepository(scope).watchSettings());
    final mockSettings = await firstOf(MockSettingsRepository(store).watchSettings());
    List<Object?> setting(dynamic s) => [s.shopName, s.storeKind, s.storeProfile, s.aiInstructions, s.tone, s.emojis, s.quietHoursOn, s.quietStartHour, s.quietEndHour, s.fallbackMinutes, s.parcelOpeningAllowed, s.notifyQuestions, s.notifyOrders, s.notifyBudget, s.notifyEveningRecap, s.paused];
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
    final conversations = await firstOf(SupabaseConversationRepository(scope, noApi).watchConversations());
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
      [for (final a in activity) [a.kind, a.at, target(a.target, liveConversationOwner), liveCustomerNames[a.customerId], a.orderId, a.amount, a.word, productNames[a.productId], a.variantLabel, a.remembered]],
      [for (final a in mockActivity) [a.kind, a.at, target(a.target, mockConversationOwner), mockCustomerNames[a.customerId], a.orderId, a.amount, a.word, mockProductNames[a.productId], a.variantLabel, a.remembered]],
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
      [for (final i in o.items) [products[i.productId], i.variantLabel, i.quantity]],
      [for (final e in o.events) [e.actor, e.kind, e.at, couriers[e.courierId], e.amount, e.status, e.note]],
    ];
    final orders = await firstOf(SupabaseOrderRepository(scope, noApi).watchOrders());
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
      TextMessage() => ['text', m.id, m.sender, m.at, m.text, m.why, m.status, m.relayed, m.original, m.template],
      VoiceMessage() => ['voice', m.id, m.at, m.duration, m.transcript],
      ImageMessage() => ['image', m.id, m.at, products[m.productId], m.variantLabel, m.caption, m.why, m.status],
      RecapMessage() => ['recap', m.id, m.at, [for (final l in m.lines) [l.label, l.amount]], m.total, m.address, m.question, m.why, m.status],
      SystemMessage() => ['system', m.id, m.at, m.event, ads[m.adId], m.reason, m.orderId, m.orderStatus, m.word, m.requestKind],
      ChoicesMessage() => ['choices', m.id, m.at, m.text, [for (final c in m.choices) c.id], m.why, m.status],
    };
    final conversations = await firstOf(SupabaseConversationRepository(scope, noApi).watchConversations());
    final mockConversations = await firstOf(MockConversationRepository(store).watchConversations());
    expectSame(
      'conversations',
      [for (final c in conversations) [liveCustomers[c.customerId], c.mode, c.unread, liveAds[c.adId], c.language, c.orderId, double.parse(c.cost.toStringAsFixed(2)), c.freeUntil, c.lastActivityAt, [for (final m in c.messages) message(m, liveAds, liveProducts)]]],
      [for (final c in mockConversations) [mockCustomers[c.customerId], c.mode, c.unread, mockAds[c.adId], c.language, c.orderId, double.parse(c.cost.toStringAsFixed(2)), c.freeUntil, c.lastActivityAt, [for (final m in c.messages) message(m, mockAds, mockProducts)]]],
    );

    // The questions and requests point to a conversation: compared through the customer it belongs to.
    final liveOwner = {for (final c in conversations) c.id: liveCustomers[c.customerId], Escalation.sandboxConversationId: 'sandbox'};
    final mockOwner = {for (final c in mockConversations) c.id: mockCustomers[c.customerId], Escalation.sandboxConversationId: 'sandbox'};
    final liveEscalations = SupabaseEscalationRepository(scope, noApi);
    final mockEscalations = MockEscalationRepository(store);
    List<Object?> question(Escalation e, Map<String, String?> owner) => [
      owner[e.conversationId], e.reason, e.at, e.question, e.questionFr, e.summary, e.questionAr, e.summaryAr,
      [for (final s in e.suggestions) [s.text, s.adapted]],
      e.scope, e.city, e.blockedDraft == null ? null : [e.blockedDraft!.before, e.blockedDraft!.word, e.blockedDraft!.after],
    ];
    expectSame(
      'questions',
      [for (final e in await firstOf(liveEscalations.watchEscalations())) question(e, liveOwner)],
      [for (final e in await firstOf(mockEscalations.watchEscalations())) question(e, mockOwner)],
    );
    List<Object?> request(HumanRequest r, Map<String, String?> owner) => [owner[r.conversationId], r.kind, r.orderId, r.since, r.summary, r.summaryAr, r.aiSaid, r.done];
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

  // Writes: each test undoes what it did, so the reads above stay true whatever the order.
  group('writes', () {
    Future<List<T>> all<T>(Stream<List<T>> stream) => firstOf(stream);

    parity('cities and couriers', () async {
      final cities = SupabaseCityRepository(scope, now);
      final agadir = (await all(cities.watchCities())).firstWhere((c) => c.name == 'Agadir');
      try {
        await cities.setFee('Agadir', agadir.fee + 5);
        await cities.setServed('Agadir', false);
        final changed = (await all(cities.watchCities())).firstWhere((c) => c.name == 'Agadir');
        expect([changed.fee, changed.served], [agadir.fee + 5, false]);
        await cities.addCity(const City(name: 'Essaouira', altNames: ['swira'], fee: 40, deliveryHours: 72, isNew: true));
        final added = (await all(cities.watchCities())).last;
        expect([added.name, added.altNames, added.fee, added.deliveryHours, added.served, added.isNew], ['Essaouira', ['swira'], 40, 72, true, true]);
      } finally {
        await client.from('cities').delete().eq('name', 'Essaouira');
        await client.from('cities').update({'fee_dh': agadir.fee, 'served': agadir.served}).eq('name', 'Agadir');
      }

      final couriers = SupabaseCourierRepository(scope);
      try {
        await couriers.addCourier(name: 'Test Express', phone: '661 99 88 77', cities: const ['Agadir', 'Tiznit']);
        final created = (await all(couriers.watchCouriers())).last;
        expect([created.name, created.phone, created.cities, created.active], ['Test Express', '+212 661 99 88 77', ['Agadir', 'Tiznit'], true]);
        await couriers.setActive(created.id, false);
        expect((await all(couriers.watchCouriers())).last.active, isFalse);
      } finally {
        await client.from('couriers').delete().eq('name', 'Test Express');
      }
    });

    parity('catalog: jewel, variant, stock, offers and packs', () async {
      final catalog = SupabaseCatalogRepository(scope, now);
      final before = await all(catalog.watchProducts());
      final ringCategory = (await all(catalog.watchCategories())).firstWhere((c) => c.name == 'Bagues').id;
      String? productId;
      try {
        final created = await catalog.createProduct(name: 'Bague Test', categoryId: ringCategory, price: 99, points: ['Un', 'Deux'], optionNames: ['Finition'], optionValues: [['Doré']]);
        productId = created.id;
        expect([created.name, created.categoryName, created.price, created.points, created.optionNames, created.variants.map((v) => v.label)], ['Bague Test', 'Bagues', 99, ['Un', 'Deux'], ['Finition'], ['Doré']]);
        // A new jewel goes to the top of the catalog.
        expect((await all(catalog.watchProducts())).first.id, created.id);

        await catalog.addVariant(created.id, ['Argenté']);
        var product = (await all(catalog.watchProducts())).firstWhere((p) => p.id == created.id);
        expect([for (final v in product.variants) [v.label, v.stock]], [['Doré', 0], ['Argenté', 0]]);

        final silver = product.variants.last.id;
        await catalog.adjustStock(created.id, silver, 5);
        await catalog.adjustStock(created.id, silver, -2);
        await catalog.adjustStock(created.id, silver, -99);
        product = (await all(catalog.watchProducts())).firstWhere((p) => p.id == created.id);
        expect(product.variants.last.stock, 0, reason: 'stock never goes below 0');
        await catalog.adjustStock(created.id, silver, 4);
        await catalog.saveProduct(product.copyWith(name: 'Bague Test 2', price: 149, description: 'Jolie', altNames: ['test']));
        product = (await all(catalog.watchProducts())).firstWhere((p) => p.id == created.id);
        expect([product.name, product.price, product.description, product.altNames, product.variants.last.stock], ['Bague Test 2', 149, 'Jolie', ['test'], 4]);

        for (final kind in OfferKind.values) {
          await catalog.createOffer(kind: kind, name: 'Offre test ${kind.name}', from: DateTime.utc(2026, 11), to: DateTime.utc(2026, 11, 30));
        }
        final offers = (await all(catalog.watchOffers())).where((o) => o.name.startsWith('Offre test')).toList();
        expect(offers.length, 3);
        final special = offers.firstWhere((o) => o.kind == OfferKind.specialPrice);
        expect(special.active, isFalse, reason: 'a special price needs its jewel and price first');
        await catalog.setOfferActive(offers.firstWhere((o) => o.kind == OfferKind.freeShipping).id, false);
        expect((await all(catalog.watchOffers())).firstWhere((o) => o.name == 'Offre test freeShipping').active, isFalse);

        await catalog.createPack(name: 'Pack test', productIds: [created.id, created.id, before.first.id], price: 200);
        final pack = (await all(catalog.watchPacks())).firstWhere((p) => p.name == 'Pack test');
        expect([pack.composition, pack.price, pack.separatePrice, pack.isNew], ['Bague Test 2 + Bague Test 2 + ${before.first.name}', 200, 149 * 2 + before.first.price, true]);
      } finally {
        await client.from('packs').delete().eq('name', 'Pack test');
        await client.from('offers').delete().like('name', 'Offre test%');
        if (productId != null) await client.from('products').delete().eq('id', productId);
      }
    });

    parity('learned answers, rules and settings', () async {
      final knowledge = SupabaseKnowledgeRepository(scope, now);
      final first = (await all(knowledge.watchLearned())).first;
      try {
        await knowledge.updateAnswer(first.id, 'Réponse modifiée');
        expect((await all(knowledge.watchLearned())).firstWhere((a) => a.id == first.id).answer, 'Réponse modifiée');
        final removed = await knowledge.deleteAnswer(first.id);
        expect(removed?.question, first.question);
        expect((await all(knowledge.watchLearned())).any((a) => a.id == first.id), isFalse);
        await knowledge.restoreAnswer(removed!);
        expect((await all(knowledge.watchLearned())).any((a) => a.id == first.id), isTrue);
        expect(await knowledge.deleteAnswer('00000000-0000-0000-0000-000000000000'), isNull);
      } finally {
        await client.from('knowledge_entries').update({'answer': first.answer, 'active': true}).eq('id', first.id);
      }

      final rules = await firstOf(knowledge.watchRules());
      try {
        await knowledge.saveRules(rules.copyWith(banned: [...rules.banned.skip(1), 'phrase test'], quality: 'Fiche test', returnPolicy: 'Échange test'));
        final saved = await firstOf(knowledge.watchRules());
        expect(saved.banned.toSet(), {...rules.banned.skip(1), 'phrase test'});
        expect([saved.quality, saved.returnPolicy], ['Fiche test', 'Échange test']);
      } finally {
        await knowledge.saveRules(rules);
        // The original order is the order of insertion: put the first phrase back where it was.
        await client.from('banned_phrases').delete().neq('phrase', '');
        for (final (i, phrase) in rules.banned.indexed) {
          await client.from('banned_phrases').insert({'shop_id': scope.shopId, 'phrase': phrase, 'created_at': DateTime.utc(2026, 9, 1, 9, 0, i).toIso8601String()});
        }
      }

      final settingsRepository = SupabaseSettingsRepository(scope);
      final settings = await firstOf(settingsRepository.watchSettings());
      try {
        await settingsRepository.saveSettings(settings.copyWith(shopName: 'Boutique Test', storeKind: 'Parfums', storeProfile: 'Des parfums.', aiInstructions: 'Sois brève.', tone: AiTone.warm, emojis: !settings.emojis, quietStartHour: 22, fallbackMinutes: 30, paused: true));
        final saved = await firstOf(settingsRepository.watchSettings());
        expect([saved.shopName, saved.storeKind, saved.storeProfile, saved.aiInstructions, saved.tone, saved.emojis, saved.quietStartHour, saved.fallbackMinutes, saved.paused], ['Boutique Test', 'Parfums', 'Des parfums.', 'Sois brève.', AiTone.warm, !settings.emojis, 22, 30, true]);
      } finally {
        await settingsRepository.saveSettings(settings);
      }
      expect((await firstOf(settingsRepository.watchSettings())).shopName, settings.shopName);
    });
  });

  // A screen stays open on one stream. What the seller deletes (here, or on another device) must leave that stream without
  // reloading the page: Supabase does not send a deletion to a subscription filtered on `shop_id`.
  group('deletions reach a stream that stays open', () {
    /// The latest value of [stream], kept open like a screen does.
    Future<_Open<T>> open<T>(Stream<T> stream) async {
      final opened = _Open<T>();
      opened.subscription = stream.listen(opened.receive);
      addTearDown(opened.subscription.cancel);
      await opened.until((_) => true);
      // The channel is subscribed a moment after the first read; a change made before that is read at the next one.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      return opened;
    }

    parity('a category created then deleted leaves the list', () async {
      final catalog = SupabaseCatalogRepository(scope, now);
      final categories = await open(catalog.watchCategories());
      final created = await catalog.createCategory(name: 'Catégorie à supprimer');
      try {
        await categories.until((list) => list.any((c) => c.id == created.id));
        await catalog.deleteCategory(created.id);
      } finally {
        await client.from('categories').delete().eq('name', 'Catégorie à supprimer');
      }
      await categories.until((list) => !list.any((c) => c.id == created.id));
    });

    parity('a jewel, its variant, a pack and an offer', () async {
      final catalog = SupabaseCatalogRepository(scope, now);
      final ring = (await firstOf(catalog.watchCategories())).firstWhere((c) => c.name == 'Bagues').id;
      final products = await open(catalog.watchProducts());
      final packs = await open(catalog.watchPacks());
      final offers = await open(catalog.watchOffers());
      final jewel = await catalog.createProduct(name: 'Bague à supprimer', categoryId: ring, price: 99, points: const [], optionNames: const ['Finition'], optionValues: const [['Doré']]);
      try {
        await products.until((list) => list.any((p) => p.id == jewel.id));
        await catalog.addVariant(jewel.id, ['Argenté']);
        await products.until((list) => list.firstWhere((p) => p.id == jewel.id).variants.length == 2);
        final silver = products.latest.firstWhere((p) => p.id == jewel.id).variants.last.id;
        await client.from('variants').delete().eq('id', silver);
        await products.until((list) => list.firstWhere((p) => p.id == jewel.id).variants.length == 1);

        await catalog.createPack(name: 'Pack à supprimer', productIds: [jewel.id], price: 90);
        await packs.until((list) => list.any((p) => p.name == 'Pack à supprimer'));
        await client.from('packs').delete().eq('name', 'Pack à supprimer');
        await packs.until((list) => !list.any((p) => p.name == 'Pack à supprimer'));

        await catalog.createOffer(kind: OfferKind.freeShipping, name: 'Offre à supprimer', from: DateTime.utc(2026, 11), to: DateTime.utc(2026, 11, 30));
        await offers.until((list) => list.any((o) => o.name == 'Offre à supprimer'));
        await client.from('offers').delete().eq('name', 'Offre à supprimer');
        await offers.until((list) => !list.any((o) => o.name == 'Offre à supprimer'));
      } finally {
        await client.from('products').delete().eq('id', jewel.id);
      }
      await products.until((list) => !list.any((p) => p.id == jewel.id));
    });

    parity('a city, a courier and a banned phrase', () async {
      final cities = await open(SupabaseCityRepository(scope, now).watchCities());
      final couriers = await open(SupabaseCourierRepository(scope).watchCouriers());
      final rules = await open(SupabaseKnowledgeRepository(scope, now).watchRules());
      await SupabaseCityRepository(scope, now).addCity(const City(name: 'Ville à supprimer', altNames: [], fee: 40, deliveryHours: 72));
      await SupabaseCourierRepository(scope).addCourier(name: 'Livreur à supprimer', phone: '661 99 88 77', cities: const ['Agadir']);
      await client.from('banned_phrases').insert({'shop_id': scope.shopId, 'phrase': 'phrase à supprimer'});
      try {
        await cities.until((list) => list.any((c) => c.name == 'Ville à supprimer'));
        await couriers.until((list) => list.any((c) => c.name == 'Livreur à supprimer'));
        await rules.until((value) => value.banned.contains('phrase à supprimer'));
      } finally {
        await client.from('cities').delete().eq('name', 'Ville à supprimer');
        await client.from('couriers').delete().eq('name', 'Livreur à supprimer');
        await client.from('banned_phrases').delete().eq('phrase', 'phrase à supprimer');
      }
      await cities.until((list) => !list.any((c) => c.name == 'Ville à supprimer'));
      await couriers.until((list) => !list.any((c) => c.name == 'Livreur à supprimer'));
      await rules.until((value) => !value.banned.contains('phrase à supprimer'));
    });
  });

  parity('a read that fails is tried again by itself and the stream recovers', () async {
    var calls = 0;
    final events = <String>[];
    final done = Completer<void>();
    final subscription = watchQuery<int>(scope, ['cities'], () async {
      calls++;
      if (calls < 3) throw Exception('network down');
      return calls;
    }, retryAfter: const Duration(milliseconds: 100)).listen(
      (value) {
        events.add('value $value');
        if (!done.isCompleted) done.complete();
      },
      onError: (Object _) => events.add('error'),
    );
    addTearDown(subscription.cancel);
    await done.future.timeout(const Duration(seconds: 10));
    expect(events, ['error', 'error', 'value 3']);
  });

  group('photos', () {
    parity('a photo chosen by the seller is stored and shown through a signed link', () async {
      final catalog = SupabaseCatalogRepository(scope, now, picker: _FakePicker(PickedPhoto(bytes: Uint8List.fromList(_tinyPng), extension: 'png', mimeType: 'image/png')));
      final products = await firstOf(catalog.watchProducts());
      final product = products.firstWhere((p) => p.variants.any((v) => !v.hasPhoto));
      final variant = product.variants.firstWhere((v) => !v.hasPhoto);
      final path = '${scope.shopId}/${product.id}/${variant.id}.png';
      try {
        await catalog.addPhoto(product.id, variant.id);
        final after = (await firstOf(catalog.watchProducts())).firstWhere((p) => p.id == product.id).variants.firstWhere((v) => v.id == variant.id);
        expect([after.hasPhoto, after.photoPath], [true, path]);
        final url = await client.storage.from('product-media').createSignedUrl(path, 60);
        final response = await http.get(Uri.parse(url));
        expect([response.statusCode, response.bodyBytes.length], [200, _tinyPng.length]);
      } finally {
        await client.storage.from('product-media').remove([path]);
        await client.from('variants').update({'photo_path': null}).eq('id', variant.id);
      }
    });

    parity('cancelling the picker changes nothing', () async {
      final catalog = SupabaseCatalogRepository(scope, now, picker: _FakePicker(null));
      final product = (await firstOf(catalog.watchProducts())).first;
      await catalog.addPhoto(product.id, product.variants.first.id);
      expect((await firstOf(catalog.watchProducts())).first.variants.first.photoPath, product.variants.first.photoPath);
    });
  });

  // Actions go through the API: here the API is a recorder, to check what the app asks for. (The real round trip is the
  // end-to-end scenario of step 7.)
  group('actions through the API', () {
    late List<http.Request> sent;
    late ApiClient api;
    setUp(() {
      sent = [];
      api = ApiClient(
        baseUrl: 'http://api.test',
        accessToken: () => 'jwt',
        client: MockClient((request) async {
          sent.add(request);
          return http.Response(jsonEncode({'number': 1048, 'messageId': null, 'learnedId': 'L', 'addedCity': 'Essaouira'}), 200);
        }),
      );
    });
    String path(int i) => sent[i].url.path;
    Object? body(int i) => jsonDecode(sent[i].body);

    parity('conversation actions', () async {
      final repository = SupabaseConversationRepository(scope, api);
      await repository.markRead('c1');
      await repository.sendMessage('c1', 'Salam');
      await repository.takeOver('c1');
      await repository.handBack('c1');
      expect([for (final r in sent) r.url.path], ['/conversations/c1/read', '/conversations/c1/messages', '/conversations/c1/takeover', '/conversations/c1/handback']);
      expect(body(1), {'type': 'text', 'text': 'Salam'});
      expect(sent.first.headers['Authorization'], 'Bearer jwt');
    });

    parity('order actions go by the uuid of the order the screens know by its number', () async {
      final repository = SupabaseOrderRepository(scope, api);
      final row = await client.from('orders').select('id').eq('number', 1043).single();
      final id = row['id'] as String;
      await repository.validate(1043);
      await repository.undoValidation(1043);
      await repository.setStatus(1043, OrderStatus.toValidate);
      await repository.setStatus(1043, OrderStatus.newOrder);
      await repository.assignCourier(1043, 'courier-id');
      expect([for (final r in sent) r.url.path], ['/orders/$id/validate', '/orders/$id/undo-validation', '/orders/$id/status', '/orders/$id/status', '/orders/$id/courier']);
      expect(body(2), {'to': 'to_validate'});
      expect(body(3), {'to': 'new'});
      expect(body(4), {'courierId': 'courier-id'});
      await expectLater(repository.validate(99999), throwsA(isA<ApiException>()));
      expect(sent.length, 5, reason: 'an unknown order never reaches the API');
    });

    parity('a manual order and an answer carry what the server needs', () async {
      final orders = SupabaseOrderRepository(scope, api);
      final order = await orders.createManualOrder(const ManualOrder(customerName: 'Salima', phone: '+212 661 99 88 77', city: 'Agadir', variantId: 'v'));
      expect(path(0), '/orders');
      expect(body(0), {'shopId': scope.shopId, 'customerName': 'Salima', 'phone': '+212 661 99 88 77', 'city': 'Agadir', 'variantId': 'v'});
      expect(order.id, 1048);

      final escalations = SupabaseEscalationRepository(scope, api);
      final outcome = await escalations.answer(const EscalationAnswer(escalationId: 'e1', text: 'Oui', scope: AnswerScope.general, cityToAdd: City(name: 'Essaouira', altNames: ['swira'], fee: 40, deliveryHours: 72)));
      expect(path(1), '/escalations/e1/answer');
      expect(body(1), {'text': 'Oui', 'scope': 'general', 'city': {'name': 'Essaouira', 'altNames': ['swira'], 'feeDh': 40, 'deliveryHours': 72}});
      expect([outcome.learnedId, outcome.addedCity], ['L', 'Essaouira']);
      await escalations.markHandled('h1');
      expect(path(2), '/human-requests/h1/handled');
    });
  });
}

class _FakePicker implements PhotoPicker {
  _FakePicker(this.photo);

  final PickedPhoto? photo;

  @override
  Future<PickedPhoto?> pick() async => photo;
}

/// A 1×1 PNG.
const _tinyPng = [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0, 0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
  0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

/// The latest value a stream sent, and a way to wait until it satisfies a condition.
class _Open<T> {
  late final StreamSubscription<T> subscription;
  late T latest;
  var _has = false;

  void receive(T value) {
    latest = value;
    _has = true;
  }

  Future<void> until(bool Function(T value) condition) async {
    final end = DateTime.now().add(const Duration(seconds: 8));
    while (DateTime.now().isBefore(end)) {
      if (_has && condition(latest)) return;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    fail('the stream never reached the expected value (last: ${_has ? latest : 'nothing'})');
  }
}

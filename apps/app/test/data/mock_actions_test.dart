import 'package:cod_sales_app/core/clock.dart';
import 'package:cod_sales_app/data/models/activity.dart';
import 'package:cod_sales_app/data/models/city.dart';
import 'package:cod_sales_app/data/models/conversation.dart';
import 'package:cod_sales_app/data/models/escalation.dart';
import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/models/product.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/repositories/escalation_repository.dart';
import 'package:cod_sales_app/data/repositories/order_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The simulated actions (§6 of the brief): each one changes the in-memory state,
/// and every screen watching a repository sees it.
void main() {
  late ProviderContainer container;
  setUp(() => container = ProviderContainer.test());

  Future<List<Order>> orders() => container.read(orderRepositoryProvider).watchOrders().first;
  Future<List<Conversation>> conversations() => container.read(conversationRepositoryProvider).watchConversations().first;
  Future<Conversation> conversation(String id) async => (await conversations()).firstWhere((c) => c.id == id);
  Future<Order> order(int id) async => (await orders()).firstWhere((o) => o.id == id);

  test('streams send the current value, then each change', () async {
    final repo = container.read(orderRepositoryProvider);
    final seen = <OrderStatus>[];
    final sub = repo.watchOrders().listen((list) => seen.add(list.firstWhere((o) => o.id == 1045).status));
    await pumpEventQueue();
    await repo.validate(1045);
    await pumpEventQueue();
    await sub.cancel();
    expect(seen, [OrderStatus.toValidate, OrderStatus.confirmed]);
  });

  test('validate an order, then undo within the 5 seconds', () async {
    final repo = container.read(orderRepositoryProvider);
    final before = await order(1045);
    final c1Position = (await conversations()).indexWhere((c) => c.id == 'c1');

    await repo.validate(1045);
    final validated = await order(1045);
    expect(validated.status, OrderStatus.confirmed);
    expect(validated.events.last.kind, OrderEventKind.validated);
    expect(validated.events.last.at, referenceNow);
    // Like in the prototype, the confirmation does not move the conversation up.
    expect((await conversations()).indexWhere((c) => c.id == 'c1'), c1Position);
    final confirmation = (await conversation('c1')).messages.last as TextMessage;
    expect(confirmation.text, 'Commande #1045 confirmée. Total : 218\u00A0DH. Le livreur vous appellera avant de passer. Merci !');
    expect(confirmation.template, isTrue);
    final activity = await container.read(activityRepositoryProvider).watchActivity().first;
    expect(activity.first.kind, ActivityKind.sellerValidated);
    expect((await container.read(statsRepositoryProvider).watchCosts().first).extraToday, closeTo(0.21, 1e-9));

    await repo.undoValidation(1045);
    final undone = await order(1045);
    expect(undone.status, OrderStatus.toValidate);
    expect(undone.events.length, before.events.length);
    expect((await conversations()).indexWhere((c) => c.id == 'c1'), c1Position);
    expect((await conversation('c1')).messages.length, 12);
    expect((await container.read(activityRepositoryProvider).watchActivity().first).length, 5);
    expect((await container.read(statsRepositoryProvider).watchCosts().first).extraToday, closeTo(0.21, 1e-9));
  });

  test('answer a question for all customers: sent adapted, remembered', () async {
    final repo = container.read(escalationRepositoryProvider);
    const text = 'Pas de gravure, mais nous pouvons ajouter une petite carte avec le prénom.';
    final outcome = await repo.answer(const EscalationAnswer(escalationId: 'e1', text: text, scope: AnswerScope.general));

    final c3 = await conversation('c3');
    expect(c3.mode, ConversationMode.ai);
    final reply = c3.messages.last as TextMessage;
    expect(reply.relayed, isTrue);
    expect(reply.original, text);
    expect(reply.text, 'Pas de gravure pour le moment, mais nous pouvons ajouter une petite carte avec le prénom, offerte.');
    expect((await repo.watchEscalations().first).map((e) => e.id), ['e4', 'e2', 'e3']);

    final learned = await container.read(knowledgeRepositoryProvider).watchLearned().first;
    expect(learned.length, 8);
    expect(learned.first.id, outcome.learnedId);
    expect(learned.first.question, 'Vous pouvez graver un prénom sur la bague ?');
    expect(learned.first.sourceCustomer, 'Nora A.');
    expect(learned.first.isNew, isTrue);
    final activity = (await container.read(activityRepositoryProvider).watchActivity().first).first;
    expect([activity.kind, activity.remembered, activity.customerId], [ActivityKind.sellerAnswered, true, 'k4']);
  });

  test('unknown city: the answer adds it to the delivery table', () async {
    final outcome = await container
        .read(escalationRepositoryProvider)
        .answer(
          const EscalationAnswer(
            escalationId: 'e2',
            text: 'Oui, nous livrons à Tiznit en 48 h, pour 25 DH.',
            scope: AnswerScope.general,
            cityToAdd: City(name: 'Tiznit', altNames: ['tiznit'], fee: 25, deliveryHours: 48),
          ),
        );
    expect(outcome.addedCity, 'Tiznit');
    final cities = await container.read(cityRepositoryProvider).watchCities().first;
    expect(cities.length, 7);
    expect([cities.last.name, cities.last.fee, cities.last.isNew], ['Tiznit', 25, true]);
  });

  test('a complaint answered for this customer only stays to handle and is not learned', () async {
    await container
        .read(escalationRepositoryProvider)
        .answer(const EscalationAnswer(escalationId: 'e4', text: 'Envoyez-moi une photo.', scope: AnswerScope.particular));
    expect((await conversation('c5')).mode, ConversationMode.toHandle);
    expect((await container.read(knowledgeRepositoryProvider).watchLearned().first).length, 7);
  });

  test('change a status: a courier is assigned when preparation starts', () async {
    final repo = container.read(orderRepositoryProvider);
    await repo.setStatus(1042, OrderStatus.preparing);
    final o = await order(1042);
    expect(o.status, OrderStatus.preparing);
    expect(o.courierId, 'cr1');
    expect(o.events.reversed.take(2).map((e) => e.kind), [OrderEventKind.statusChanged, OrderEventKind.courierAssigned]);

    await repo.setStatus(1041, OrderStatus.shipped);
    expect((await order(1041)).courierId, 'cr2');

    final count = o.events.length;
    await repo.setStatus(1042, OrderStatus.preparing);
    expect((await order(1042)).events.length, count);

    await repo.setStatus(1042, OrderStatus.delivered);
    expect((await order(1042)).events.last.actor, OrderActor.courier);
  });

  test('take over a conversation, then hand it back', () async {
    final repo = container.read(conversationRepositoryProvider);
    await repo.takeOver('c1');
    var c1 = await conversation('c1');
    expect(c1.mode, ConversationMode.seller);
    expect((c1.messages.last as SystemMessage).event, SystemEvent.takenOver);

    await repo.sendMessage('c1', '  Merci Khadija !  ');
    c1 = await conversation('c1');
    final mine = c1.messages.last as TextMessage;
    expect([mine.sender, mine.text, mine.status], [MessageSender.seller, 'Merci Khadija !', DeliveryStatus.delivered]);

    await repo.handBack('c1');
    c1 = await conversation('c1');
    expect(c1.mode, ConversationMode.ai);
    expect((c1.messages.last as SystemMessage).event, SystemEvent.handedBack);
    expect(c1.messages.map((m) => m.id).toSet().length, c1.messages.length);
  });

  test('a request for a human marked as handled goes back to the AI', () async {
    await container.read(escalationRepositoryProvider).markHandled('h1');
    final requests = await container.read(escalationRepositoryProvider).watchHumanRequests().first;
    expect(requests.where((h) => !h.done).map((h) => h.id), ['h2', 'h3']);
    expect((await conversation('c5')).mode, ConversationMode.ai);
  });

  test('a manual order is created confirmed, with the delivery fee of the city', () async {
    final created = await container
        .read(orderRepositoryProvider)
        .createManualOrder(
          const ManualOrder(customerName: 'Salma Idrissi', phone: '+212 661 00 11 22', city: 'Agadir', productId: 'p1', metal: Metal.rose),
        );
    expect(
      [created.id, created.status, created.fee, created.total, created.items.single.size],
      [1049, OrderStatus.confirmed, 19, 148, '54'],
    );
    expect((await orders()).first.id, 1049);
    final customers = await container.read(customerRepositoryProvider).watchCustomers().first;
    expect(customers.last.shortName, 'Salma I.');
  });

  test('catalog: stock never below 0, photo added, new variant without photo', () async {
    final repo = container.read(catalogRepositoryProvider);
    await repo.adjustStock('p1', 'p1-rose-58', -1);
    await repo.addPhoto('p4', 'p4-silver-u');
    await repo.addVariant('p6', Metal.silver);
    final products = await repo.watchProducts().first;
    final p1 = products.firstWhere((p) => p.id == 'p1');
    expect(p1.variants.firstWhere((v) => v.id == 'p1-rose-58').stock, 0);
    expect(products.fold(0, (n, p) => n + p.missingPhotoCount), 1);
    final p6 = products.firstWhere((p) => p.id == 'p6');
    expect(p6.metals, [Metal.gold, Metal.rose, Metal.silver]);
    expect([p6.variants.last.stock, p6.variants.last.hasPhoto], [0, false]);
  });

  test('learned answers can be deleted and restored', () async {
    final repo = container.read(knowledgeRepositoryProvider);
    final deleted = await repo.deleteAnswer('L3');
    expect((await repo.watchLearned().first).length, 6);
    await repo.restoreAnswer(deleted!);
    expect((await repo.watchLearned().first).first.id, 'L3');
  });

  test('new messages take the time of the app clock', () async {
    container.read(clockProvider.notifier).advance(const Duration(minutes: 3));
    await container.read(conversationRepositoryProvider).sendMessage('c7', 'Bonsoir');
    expect((await conversation('c7')).lastActivityAt, DateTime.utc(2026, 10, 21, 21, 45));
    expect((await conversations()).first.id, 'c7');
  });

  test('pausing the AI is a setting every screen sees', () async {
    final repo = container.read(settingsRepositoryProvider);
    final settings = await repo.watchSettings().first;
    await repo.saveSettings(settings.copyWith(paused: true));
    expect((await repo.watchSettings().first).paused, isTrue);
  });
}

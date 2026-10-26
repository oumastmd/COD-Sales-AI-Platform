import '../../core/clock.dart';
import '../models/activity.dart';
import '../models/ad.dart';
import '../models/city.dart';
import '../models/conversation.dart';
import '../models/courier.dart';
import '../models/customer.dart';
import '../models/escalation.dart';
import '../models/knowledge.dart';
import '../models/message.dart';
import '../models/offer.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/settings.dart';
import '../models/stats.dart';
import 'seed/catalog_seed.dart';
import 'seed/conversations_seed.dart';
import 'seed/customers_seed.dart';
import 'seed/escalations_seed.dart';
import 'seed/knowledge_seed.dart';
import 'seed/orders_seed.dart';
import 'seed/places_seed.dart';
import 'seed/shop_seed.dart';
import 'seed/stats_seed.dart';
import 'value_store.dart';

/// In-memory backend: the state of the prototype, shared by the mock repositories.
///
/// The repositories change it the way the server will (send the WhatsApp message,
/// log the event, count the cost), so every screen sees the same data.
class MockStore {
  MockStore({DateTime Function()? now}) : _now = now ?? (() => referenceNow) {
    final products = seedProducts();
    categories = ValueStore(List.unmodifiable(seedCategories()));
    final customers = seedCustomers();
    final cities = seedCities();
    this.products = ValueStore(List.unmodifiable(products));
    this.customers = ValueStore(List.unmodifiable(customers));
    this.cities = ValueStore(List.unmodifiable(cities));
    orders = ValueStore(List.unmodifiable(seedOrders(customers: customers, cities: cities, products: products)));
    conversations = ValueStore(_sortedByActivity(seedConversations(messageIds)));
  }

  final DateTime Function() _now;

  /// Current time of the app clock.
  DateTime get now => _now();

  final messageIds = MessageIds();

  late final ValueStore<List<Category>> categories;
  late final ValueStore<List<Product>> products;
  late final ValueStore<List<Customer>> customers;
  late final ValueStore<List<City>> cities;
  late final ValueStore<List<Order>> orders;

  /// Most recent first.
  late final ValueStore<List<Conversation>> conversations;
  final ads = ValueStore<List<Ad>>(List.unmodifiable(seedAds()));
  final packs = ValueStore<List<Pack>>(List.unmodifiable(seedPacks()));
  final offers = ValueStore<List<Offer>>(List.unmodifiable(seedOffers()));
  final couriers = ValueStore<List<Courier>>(List.unmodifiable(seedCouriers()));
  final escalations = ValueStore<List<Escalation>>(List.unmodifiable(seedEscalations()));
  final humanRequests = ValueStore<List<HumanRequest>>(List.unmodifiable(seedHumanRequests()));
  final learned = ValueStore<List<LearnedAnswer>>(List.unmodifiable(seedLearned()));
  final rules = ValueStore<ShopRules>(seedRules());
  final settings = ValueStore<AiSettings>(seedSettings());
  final costs = ValueStore<CostLedger>(CostLedger(days: List.unmodifiable(seedDays())));
  final shopStats = ValueStore<ShopStats>(seedShopStats());
  final activity = ValueStore<List<Activity>>(List.unmodifiable(seedActivity()));

  // Ids created at runtime continue after the seeded ones (L8, p9, o4, cr3…).
  final _counters = <String, int>{'L': 7, 'p': 8, 'o': 3, 'cr': 2, 'km': 0, 'v': 0};

  String nextId(String prefix) {
    final n = (_counters[prefix] ?? 0) + 1;
    _counters[prefix] = n;
    return '$prefix$n';
  }

  Customer? customer(String id) => _firstWhere(customers.value, (c) => c.id == id);
  Order? order(int id) => _firstWhere(orders.value, (o) => o.id == id);
  Conversation? conversation(String id) => _firstWhere(conversations.value, (c) => c.id == id);

  /// The conversation of a customer (one per customer).
  Conversation? conversationOf(String customerId) => _firstWhere(conversations.value, (c) => c.customerId == customerId);

  void updateList<T>(ValueStore<List<T>> store, bool Function(T item) where, T Function(T item) change) =>
      store.update((items) => List.unmodifiable([for (final item in items) where(item) ? change(item) : item]));

  void updateOrder(int id, Order Function(Order order) change) => updateList(orders, (o) => o.id == id, change);

  /// Changes a conversation and keeps the list sorted by last activity; [toTop] puts it first among equal times.
  void updateConversation(String id, Conversation Function(Conversation conversation) change, {bool toTop = false}) {
    final list = conversations.value.toList();
    final i = list.indexWhere((c) => c.id == id);
    if (i < 0) return;
    final changed = change(list.removeAt(i));
    toTop ? list.insert(0, changed) : list.insert(i, changed);
    conversations.value = _sortedByActivity(list);
  }

  /// Adds a message; [bump] moves the conversation to the top with the message time (see [Conversation.lastActivityAt]).
  void appendMessage(String conversationId, Message message, {bool bump = true}) => updateConversation(
    conversationId,
    (c) => c.copyWith(messages: [...c.messages, message], lastActivityAt: bump ? message.at : null),
    toTop: bump,
  );

  void addActivity(Activity entry) => activity.update((list) => List.unmodifiable([entry, ...list]));

  /// Cost of today's actions (WhatsApp templates…), in dirhams.
  void addCost(double amount) => costs.update((ledger) => CostLedger(days: ledger.days, extraToday: ledger.extraToday + amount));

  Future<void> dispose() async {
    for (final store in <ValueStore<Object>>[
      categories, products, customers, cities, orders, conversations, ads, packs, offers, couriers, escalations, //
      humanRequests, learned, rules, settings, costs, shopStats, activity,
    ]) {
      await store.close();
    }
  }

  /// Latest activity first; equal times keep their current order.
  static List<Conversation> _sortedByActivity(List<Conversation> list) {
    final indexed = list.indexed.toList()
      ..sort((a, b) {
        final byTime = b.$2.lastActivityAt.compareTo(a.$2.lastActivityAt);
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return List.unmodifiable([for (final (_, c) in indexed) c]);
  }

  static T? _firstWhere<T>(List<T> items, bool Function(T item) test) {
    for (final item in items) {
      if (test(item)) return item;
    }
    return null;
  }
}

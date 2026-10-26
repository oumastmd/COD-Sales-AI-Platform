import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/activity.dart';
import 'models/ad.dart';
import 'models/city.dart';
import 'models/conversation.dart';
import 'models/courier.dart';
import 'models/customer.dart';
import 'models/escalation.dart';
import 'models/knowledge.dart';
import 'models/offer.dart';
import 'models/order.dart';
import 'models/product.dart';
import 'models/settings.dart';
import 'models/stats.dart';
import 'providers.dart';

/// The collections the screens watch. Each one follows its repository stream, so every change
/// (validation, answer, new message…) reaches all the screens at once.
final categoriesProvider = StreamProvider<List<Category>>((ref) => ref.watch(catalogRepositoryProvider).watchCategories());
final productsProvider = StreamProvider<List<Product>>((ref) => ref.watch(catalogRepositoryProvider).watchProducts());
final conversationsProvider = StreamProvider<List<Conversation>>((ref) => ref.watch(conversationRepositoryProvider).watchConversations());
final ordersProvider = StreamProvider<List<Order>>((ref) => ref.watch(orderRepositoryProvider).watchOrders());
final escalationsProvider = StreamProvider<List<Escalation>>((ref) => ref.watch(escalationRepositoryProvider).watchEscalations());
final humanRequestsProvider = StreamProvider<List<HumanRequest>>((ref) => ref.watch(escalationRepositoryProvider).watchHumanRequests());
final learnedProvider = StreamProvider<List<LearnedAnswer>>((ref) => ref.watch(knowledgeRepositoryProvider).watchLearned());
final settingsProvider = StreamProvider<AiSettings>((ref) => ref.watch(settingsRepositoryProvider).watchSettings());

final customersProvider = StreamProvider<List<Customer>>((ref) => ref.watch(customerRepositoryProvider).watchCustomers());
final citiesProvider = StreamProvider<List<City>>((ref) => ref.watch(cityRepositoryProvider).watchCities());
final couriersProvider = StreamProvider<List<Courier>>((ref) => ref.watch(courierRepositoryProvider).watchCouriers());
final adsProvider = StreamProvider<List<Ad>>((ref) => ref.watch(catalogRepositoryProvider).watchAds());
final packsProvider = StreamProvider<List<Pack>>((ref) => ref.watch(catalogRepositoryProvider).watchPacks());
final offersProvider = StreamProvider<List<Offer>>((ref) => ref.watch(catalogRepositoryProvider).watchOffers());
final rulesProvider = StreamProvider<ShopRules>((ref) => ref.watch(knowledgeRepositoryProvider).watchRules());
final costsProvider = StreamProvider<CostLedger>((ref) => ref.watch(statsRepositoryProvider).watchCosts());
final shopStatsProvider = StreamProvider<ShopStats>((ref) => ref.watch(statsRepositoryProvider).watchShopStats());
final activityProvider = StreamProvider<List<Activity>>((ref) => ref.watch(activityRepositoryProvider).watchActivity());

/// Lookups by id, rebuilt when the collection changes.
final customersByIdProvider = Provider<Map<String, Customer>>((ref) => {for (final c in ref.watch(customersProvider).value ?? const <Customer>[]) c.id: c});
final productsByIdProvider = Provider<Map<String, Product>>((ref) => {for (final p in ref.watch(productsProvider).value ?? const <Product>[]) p.id: p});
final adsByIdProvider = Provider<Map<String, Ad>>((ref) => {for (final a in ref.watch(adsProvider).value ?? const <Ad>[]) a.id: a});
final couriersByIdProvider = Provider<Map<String, Courier>>((ref) => {for (final c in ref.watch(couriersProvider).value ?? const <Courier>[]) c.id: c});
final conversationsByIdProvider = Provider<Map<String, Conversation>>(
  (ref) => {for (final c in ref.watch(conversationsProvider).value ?? const <Conversation>[]) c.id: c},
);

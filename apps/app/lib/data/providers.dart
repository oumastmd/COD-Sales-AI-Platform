import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart';
import 'mock/mock_catalog_repository.dart';
import 'mock/mock_conversation_repository.dart';
import 'mock/mock_demo_server.dart';
import 'mock/mock_escalation_repository.dart';
import 'mock/mock_order_repository.dart';
import 'mock/mock_shop_repositories.dart';
import 'mock/mock_store.dart';
import 'repositories/activity_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/city_repository.dart';
import 'repositories/conversation_repository.dart';
import 'repositories/courier_repository.dart';
import 'repositories/customer_repository.dart';
import 'repositories/escalation_repository.dart';
import 'repositories/knowledge_repository.dart';
import 'repositories/order_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/stats_repository.dart';

/// The in-memory backend. Screens never read it: they only see the repository interfaces below,
/// which will be implemented with Supabase and the API later.
final mockStoreProvider = Provider<MockStore>((ref) {
  final store = MockStore(now: () => ref.read(clockProvider));
  ref.onDispose(store.dispose);
  return store;
});

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) => MockCatalogRepository(ref.watch(mockStoreProvider)));
final customerRepositoryProvider = Provider<CustomerRepository>((ref) => MockCustomerRepository(ref.watch(mockStoreProvider)));
final conversationRepositoryProvider = Provider<ConversationRepository>((ref) => MockConversationRepository(ref.watch(mockStoreProvider)));
final orderRepositoryProvider = Provider<OrderRepository>((ref) => MockOrderRepository(ref.watch(mockStoreProvider)));
final escalationRepositoryProvider = Provider<EscalationRepository>((ref) => MockEscalationRepository(ref.watch(mockStoreProvider)));
final cityRepositoryProvider = Provider<CityRepository>((ref) => MockCityRepository(ref.watch(mockStoreProvider)));
final courierRepositoryProvider = Provider<CourierRepository>((ref) => MockCourierRepository(ref.watch(mockStoreProvider)));
final knowledgeRepositoryProvider = Provider<KnowledgeRepository>((ref) => MockKnowledgeRepository(ref.watch(mockStoreProvider)));
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) => MockSettingsRepository(ref.watch(mockStoreProvider)));
final statsRepositoryProvider = Provider<StatsRepository>((ref) => MockStatsRepository(ref.watch(mockStoreProvider)));
final activityRepositoryProvider = Provider<ActivityRepository>((ref) => MockActivityRepository(ref.watch(mockStoreProvider)));

/// The events of the guided demo (the customer writes, the AI answers, an order arrives). Mock only.
final demoServerProvider = Provider<MockDemoServer>((ref) => MockDemoServer(ref.watch(mockStoreProvider)));

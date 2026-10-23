import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/config.dart';
import '../core/clock.dart';
import 'api/api_client.dart';
import 'auth/auth_repository.dart';
import 'mock/mock_auth_repository.dart';
import 'supabase/supabase_auth_repository.dart';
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

/// Where the data comes from (`--dart-define=DATA_SOURCE=demo|live`). Overridden in tests.
final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);

/// The API client, signed with the seller's Supabase token. Live mode only.
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    baseUrl: ref.watch(appConfigProvider).apiUrl,
    accessToken: () =>
        Supabase.instance.client.auth.currentSession?.accessToken,
  );
  ref.onDispose(client.close);
  return client;
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ref.watch(appConfigProvider).isLive ? SupabaseAuthRepository(Supabase.instance.client) : MockAuthRepository(),
);

/// The shop of the signed-in seller (null: signed out). Loading while the stored session is being checked.
final membershipProvider = StreamProvider<ShopMembership?>((ref) => ref.watch(authRepositoryProvider).watchMembership());

/// The shop the app works on. Only read once the seller is signed in.
final currentShopProvider = Provider<ShopMembership>((ref) {
  final membership = ref.watch(membershipProvider).value;
  if (membership == null) throw StateError('No signed-in shop');
  return membership;
});

/// The in-memory backend. Screens never read it: they only see the repository interfaces below,
/// implemented by the `Mock…` classes in demo mode and, in live mode, by the Supabase ones (M5 step 2 on; until then they stay simulated).
final mockStoreProvider = Provider<MockStore>((ref) {
  final store = MockStore(now: () => ref.read(clockProvider));
  ref.onDispose(store.dispose);
  return store;
});

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => MockCatalogRepository(ref.watch(mockStoreProvider)),
);
final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => MockCustomerRepository(ref.watch(mockStoreProvider)),
);
final conversationRepositoryProvider = Provider<ConversationRepository>(
  (ref) => MockConversationRepository(ref.watch(mockStoreProvider)),
);
final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => MockOrderRepository(ref.watch(mockStoreProvider)),
);
final escalationRepositoryProvider = Provider<EscalationRepository>(
  (ref) => MockEscalationRepository(ref.watch(mockStoreProvider)),
);
final cityRepositoryProvider = Provider<CityRepository>(
  (ref) => MockCityRepository(ref.watch(mockStoreProvider)),
);
final courierRepositoryProvider = Provider<CourierRepository>(
  (ref) => MockCourierRepository(ref.watch(mockStoreProvider)),
);
final knowledgeRepositoryProvider = Provider<KnowledgeRepository>(
  (ref) => MockKnowledgeRepository(ref.watch(mockStoreProvider)),
);
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => MockSettingsRepository(ref.watch(mockStoreProvider)),
);
final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => MockStatsRepository(ref.watch(mockStoreProvider)),
);
final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => MockActivityRepository(ref.watch(mockStoreProvider)),
);

/// The events of the guided demo (the customer writes, the AI answers, an order arrives). Mock only.
final demoServerProvider = Provider<MockDemoServer>(
  (ref) => MockDemoServer(ref.watch(mockStoreProvider)),
);

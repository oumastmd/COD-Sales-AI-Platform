import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/config.dart';
import '../core/clock.dart';
import 'api/api_client.dart';
import 'api/sandbox_api.dart';
import 'auth/auth_repository.dart';
import 'media/photo_picker.dart';
import 'mock/mock_auth_repository.dart';
import 'supabase/supabase_auth_repository.dart';
import 'supabase/supabase_catalog_repository.dart';
import 'supabase/supabase_conversation_repository.dart';
import 'supabase/supabase_customer_repository.dart';
import 'supabase/supabase_escalation_repository.dart';
import 'supabase/supabase_order_repository.dart';
import 'supabase/supabase_places_repositories.dart';
import 'supabase/supabase_shop_repositories.dart';
import 'supabase/supabase_support.dart';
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

/// The API client, signed with the seller's Supabase token. Live mode only.
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    baseUrl: ref.watch(appConfigProvider).apiUrl,
    accessToken: () => Supabase.instance.client.auth.currentSession?.accessToken,
  );
  ref.onDispose(client.close);
  return client;
});

/// How many requests are on their way to the API (always 0 in the demo): drives the progress bar along the top.
final apiPendingProvider = Provider<ValueListenable<int>>((ref) => ref.watch(appConfigProvider).isLive ? ref.watch(apiClientProvider).pending : ValueNotifier<int>(0));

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
/// implemented by the `Mock…` classes in demo mode and by the `Supabase…` ones in live mode.
final mockStoreProvider = Provider<MockStore>((ref) {
  final store = MockStore(now: () => ref.read(clockProvider));
  ref.onDispose(store.dispose);
  return store;
});

bool _live(Ref ref) => ref.watch(appConfigProvider).isLive;

/// Opens the system picker for a photo (live mode). Overridden in tests.
final photoPickerProvider = Provider<PhotoPicker>((ref) => ImagePickerPhotoPicker());

/// The sandbox of the server (live mode): the seller's agent on a test conversation.
final sandboxApiProvider = Provider<SandboxApi>((ref) => SandboxApi(ref.watch(apiClientProvider), ref.watch(currentShopProvider).shopId));

/// The Supabase client and the shop of the signed-in seller. Live mode only.
final shopScopeProvider = Provider<ShopScope>((ref) => ShopScope(client: Supabase.instance.client, shopId: ref.watch(currentShopProvider).shopId));

DateTime Function() _now(Ref ref) => () => ref.read(clockProvider);

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => _live(ref) ? SupabaseCatalogRepository(ref.watch(shopScopeProvider), _now(ref), picker: ref.watch(photoPickerProvider)) : MockCatalogRepository(ref.watch(mockStoreProvider)),
);
final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => _live(ref) ? SupabaseCustomerRepository(ref.watch(shopScopeProvider)) : MockCustomerRepository(ref.watch(mockStoreProvider)),
);
final conversationRepositoryProvider = Provider<ConversationRepository>(
  (ref) => _live(ref) ? SupabaseConversationRepository(ref.watch(shopScopeProvider), ref.watch(apiClientProvider)) : MockConversationRepository(ref.watch(mockStoreProvider)),
);
final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => _live(ref) ? SupabaseOrderRepository(ref.watch(shopScopeProvider), ref.watch(apiClientProvider)) : MockOrderRepository(ref.watch(mockStoreProvider)),
);
final escalationRepositoryProvider = Provider<EscalationRepository>(
  (ref) => _live(ref) ? SupabaseEscalationRepository(ref.watch(shopScopeProvider), ref.watch(apiClientProvider)) : MockEscalationRepository(ref.watch(mockStoreProvider)),
);
final cityRepositoryProvider = Provider<CityRepository>(
  (ref) => _live(ref) ? SupabaseCityRepository(ref.watch(shopScopeProvider), _now(ref)) : MockCityRepository(ref.watch(mockStoreProvider)),
);
final courierRepositoryProvider = Provider<CourierRepository>(
  (ref) => _live(ref) ? SupabaseCourierRepository(ref.watch(shopScopeProvider)) : MockCourierRepository(ref.watch(mockStoreProvider)),
);
final knowledgeRepositoryProvider = Provider<KnowledgeRepository>(
  (ref) => _live(ref) ? SupabaseKnowledgeRepository(ref.watch(shopScopeProvider), _now(ref)) : MockKnowledgeRepository(ref.watch(mockStoreProvider)),
);
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => _live(ref) ? SupabaseSettingsRepository(ref.watch(shopScopeProvider)) : MockSettingsRepository(ref.watch(mockStoreProvider)),
);
final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => _live(ref) ? SupabaseStatsRepository(ref.watch(shopScopeProvider), _now(ref)) : MockStatsRepository(ref.watch(mockStoreProvider)),
);
final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => _live(ref) ? SupabaseActivityRepository(ref.watch(shopScopeProvider)) : MockActivityRepository(ref.watch(mockStoreProvider)),
);

/// The events of the guided demo (the customer writes, the AI answers, an order arrives). Mock only.
final demoServerProvider = Provider<MockDemoServer>(
  (ref) => MockDemoServer(ref.watch(mockStoreProvider)),
);

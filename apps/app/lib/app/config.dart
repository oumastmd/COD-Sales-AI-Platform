import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the app gets its data. `demo` (default): simulated in-memory data, no connection, used by the tests and the guided demo.
/// `live`: the seller's real account on Supabase and the API.
///
/// Set with `--dart-define`, e.g. `flutter run --dart-define=DATA_SOURCE=live`. Only public values live here: the address of
/// Supabase, its publishable key and the address of the API. Never a secret key.
enum DataSource { demo, live }

class AppConfig {
  const AppConfig({
    required this.dataSource,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    required this.apiUrl,
  });

  /// Reads the `--dart-define` values; the defaults are the local development stack (`npx supabase start`, `npm run start:dev`).
  factory AppConfig.fromEnvironment() => AppConfig(
    dataSource: const String.fromEnvironment('DATA_SOURCE') == 'live'
        ? DataSource.live
        : DataSource.demo,
    supabaseUrl: const String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: 'http://127.0.0.1:54321',
    ),
    // The local stack's publishable key is the same on every machine; it is public by design.
    supabasePublishableKey: const String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
      defaultValue: 'sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH',
    ),
    apiUrl: const String.fromEnvironment(
      'API_URL',
      defaultValue: 'http://127.0.0.1:3000',
    ),
  );

  final DataSource dataSource;
  final String supabaseUrl;
  final String supabasePublishableKey;
  final String apiUrl;

  bool get isLive => dataSource == DataSource.live;
}

/// Where the data comes from (`--dart-define=DATA_SOURCE=demo|live`). Overridden in tests.
final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromEnvironment());

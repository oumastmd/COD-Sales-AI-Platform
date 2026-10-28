// The real app on the real local stack: the screens, the Supabase repositories, the API client, the database. Nothing is
// simulated but the sign-in screen (the session is opened by the test) and the photo picker. Used by the functional audit
// (docs/14-app-audit): each test does what the seller does, then looks at the screen, the database and a second client.
//
// Not part of the default run (they change the demo shop, which the parity tests expect untouched, and start the API):
//
//   npx supabase db reset && flutter test --dart-define=LIVE=true --concurrency=1 test/live
//
// Needs `npx supabase start` (and `npm install` in apps/api); skipped when the local stack is not running. Reset the database
// afterwards.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cod_sales_app/app/app.dart';
import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/config.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/app/shell/app_shell.dart';
import 'package:cod_sales_app/core/clock.dart';
import 'package:cod_sales_app/data/api/api_client.dart';
import 'package:cod_sales_app/data/auth/auth_repository.dart';
import 'package:cod_sales_app/data/media/photo_picker.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/supabase/supabase_support.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers.dart';
export '../helpers.dart' show settle, routeLocation, fr;
import 'live_api.dart';

const _config = AppConfig(dataSource: DataSource.live, supabaseUrl: 'http://127.0.0.1:54321', supabasePublishableKey: 'sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH', apiUrl: 'http://127.0.0.1:3000');

/// The seller's choice in the photo dialog, which no test can open.
class _Picker implements PhotoPicker {
  _Picker(this.photo);

  final PickedPhoto? photo;

  @override
  Future<PickedPhoto?> pick() async => photo;
}

/// A 1 × 1 pixel PNG.
final tinyPng = PickedPhoto(
  bytes: Uint8List.fromList(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0, 0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
    0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]),
  extension: 'png',
  mimeType: 'image/png',
);

class _Auth implements AuthRepository {
  _Auth(this.membership);

  final ShopMembership membership;

  @override
  Stream<ShopMembership?> watchMembership() async* {
    yield membership;
  }

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> signOut() async {}
}

/// The socket opens here, outside the test's fake clock (its heartbeat timers must not count as the test's own), and one channel
/// stays on it: a socket left without any channel is closed after a delay, which a later test would then have to reopen.
void _keepSocketOpen(SupabaseClient client) {
  client.channel('keep-open').subscribe();
}

/// A seller signed in on the local stack.
class LiveShop {
  LiveShop._(this.client, this.membership);

  /// Null when the local stack is not running.
  static Future<LiveShop?> connect({String email = 'salma@boutique.ma', String password = 'motdepasse'}) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    try {
      final socket = await Socket.connect('127.0.0.1', 54321, timeout: const Duration(seconds: 1));
      await socket.close();
    } on Object {
      return null;
    }
    wallClockOffset = DateTime.now().timeZoneOffset;
    final client = SupabaseClient(_config.supabaseUrl, _config.supabasePublishableKey);
    await client.auth.signInWithPassword(email: email, password: password);
    _keepSocketOpen(client);
    final member = await client.from('shop_members').select('shop_id, role, shops(name)').eq('user_id', client.auth.currentUser!.id).single();
    return LiveShop._(client, ShopMembership(shopId: member['shop_id'] as String, shopName: (member['shops'] as Map)['name'] as String, role: MemberRole.owner, email: email));
  }

  final SupabaseClient client;
  final ShopMembership membership;

  String get shopId => membership.shopId;

  /// The same seller on another device: a second session, to see what reaches a screen opened elsewhere.
  Future<SupabaseClient> secondDevice() async {
    final other = SupabaseClient(_config.supabaseUrl, _config.supabasePublishableKey);
    await other.auth.signInWithPassword(email: membership.email, password: 'motdepasse');
    _keepSocketOpen(other);
    return other;
  }

  Future<void> dispose() => client.dispose();

  /// Another screen, the way the seller goes there.
  Future<void> leaveTo(WidgetTester tester, String path) async {
    final container = ProviderScope.containerOf(tester.element(find.byType(AppShell)));
    container.read(routerProvider).go(path);
    await live(tester);
  }

  /// The app, started on the real stack. Returns its provider container.
  Future<ProviderContainer> pump(WidgetTester tester, {Size size = desktopSize, String? at, PickedPhoto? photo, LiveApi? api}) async {
    final config = AppConfig(dataSource: DataSource.live, supabaseUrl: _config.supabaseUrl, supabasePublishableKey: _config.supabasePublishableKey, apiUrl: api?.base ?? _config.apiUrl);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          photoPickerProvider.overrideWithValue(_Picker(photo)),
          authRepositoryProvider.overrideWithValue(_Auth(membership)),
          shopScopeProvider.overrideWithValue(ShopScope(client: client, shopId: shopId)),
          apiClientProvider.overrideWith((ref) {
            final apiClient = ApiClient(baseUrl: config.apiUrl, accessToken: () => client.auth.currentSession?.accessToken);
            ref.onDispose(apiClient.close);
            return apiClient;
          }),
        ],
        child: const CodApp(),
      ),
    );
    await waitFor(tester, () => find.byType(AppShell).evaluate().isNotEmpty, what: 'the app shell');
    final container = ProviderScope.containerOf(tester.element(find.byType(AppShell)));
    // Every collection has answered once: what the seller sees on opening.
    await waitFor(tester, () => !container.read(dataStateProvider).loading, what: 'the data to load');
    if (at != null) {
      container.read(routerProvider).go(at);
      await live(tester);
    }
    return container;
  }
}

/// Lets the network and the timers of the app move: real time for the sockets, then frames for the widgets.
Future<void> live(WidgetTester tester, [Duration wait = const Duration(milliseconds: 350)]) async {
  await tester.runAsync(() => Future<void>.delayed(wait));
  await tester.pump(const Duration(milliseconds: 150));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Waits (up to [timeout]) until [condition] holds, letting the app live meanwhile; fails with [what] otherwise.
Future<void> waitFor(WidgetTester tester, bool Function() condition, {required String what, Duration timeout = const Duration(seconds: 10)}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) fail('Timed out waiting for: $what\nOn screen: ${visibleTexts()}');
    await live(tester, const Duration(milliseconds: 150));
  }
}

/// Waits until [finder] finds something.
Future<void> waitForText(WidgetTester tester, String text) => waitFor(tester, () => find.text(text).evaluate().isNotEmpty, what: 'the text « $text » on the screen');

/// Waits until [finder] finds nothing.
Future<void> waitForGone(WidgetTester tester, String text) => waitFor(tester, () => find.text(text).evaluate().isEmpty, what: 'the text « $text » to leave the screen');

/// A database read made like the test of a human would: through the seller's own session, outside the fake clock.
Future<T> db<T>(WidgetTester tester, Future<T> Function() query) async => (await tester.runAsync(query)) as T;

/// Every text on the screen, for the failure messages.
List<String> visibleTexts() => [for (final w in find.byType(Text).evaluate().map((e) => e.widget).whereType<Text>()) w.data ?? w.textSpan?.toPlainText() ?? ''];

/// Leaves the app: its streams close (their channels are removed) and the timers that follow run out, so the test ends clean.
Future<void> leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await live(tester);
  await tester.pump(const Duration(minutes: 2));
}

/// A test on the real stack, with the seller's session and a second device. Skipped when the local stack is not running.
const _enabled = bool.fromEnvironment('LIVE');

class LiveSuite {
  /// [withApi]: the API of the end-to-end scenario is started for the tests of this file (the seller's actions that go through it).
  LiveSuite({this.withApi = false});

  final bool withApi;
  LiveShop? shop;
  SupabaseClient? other;
  LiveApi? api;

  /// Call once at the top of `main`.
  void register() {
    setUpAll(() async {
      if (!_enabled) return;
      shop = await LiveShop.connect();
      if (shop != null) other = await shop!.secondDevice();
      if (shop != null && withApi) api = await LiveApi.start();
    });
    tearDownAll(() async {
      await api?.stop();
      await shop?.dispose();
      await other?.dispose();
    });
  }

  void test(String name, Future<void> Function(WidgetTester tester, LiveShop shop, SupabaseClient other) body) => testWidgets(name, (tester) async {
    final shop = this.shop;
    if (shop == null) {
      markTestSkipped(_enabled ? 'local Supabase is not running' : 'live audit: run with --dart-define=LIVE=true');
      return;
    }
    await body(tester, shop, other!);
    await leave(tester);
  });
}

/// Waits until [read] (a database query) gives [expected]; fails with what it last gave.
Future<void> waitForDb<T>(WidgetTester tester, Future<T> Function() read, T expected, {required String what}) async {
  final end = DateTime.now().add(const Duration(seconds: 10));
  T? last;
  while (DateTime.now().isBefore(end)) {
    last = await db(tester, read);
    if (jsonEncode(last) == jsonEncode(expected)) return;
    await live(tester, const Duration(milliseconds: 150));
  }
  expect(last, expected, reason: what);
}

/// SQL run as the database owner, to prepare or clean what the seller's own session cannot write (the learned answers are made
/// by the server). Needs the Docker container of the local database.
Future<String> adminSql(String sql) async {
  final container = (await Process.run('docker', ['ps', '--filter', 'name=supabase_db_', '--format', '{{.Names}}'])).stdout.toString().trim().split('\n').first;
  final result = await Process.run('docker', ['exec', container, 'psql', '-U', 'postgres', '-v', 'ON_ERROR_STOP=1', '-tA', '-c', sql]);
  if (result.exitCode != 0) fail('SQL failed: ${result.stderr}');
  return result.stdout.toString().trim();
}

/// Waits until a text on the screen contains [part] (the typography of the app puts no-break spaces where a test types plain ones).
Future<void> waitForTextContaining(WidgetTester tester, String part) =>
    waitFor(tester, () => visibleTexts().any((t) => t.replaceAll(RegExp(r'[\u00a0\u202f]'), ' ').contains(part)), what: 'a text containing « $part »');

Future<void> waitForNoTextContaining(WidgetTester tester, String part) =>
    waitFor(tester, () => !visibleTexts().any((t) => t.replaceAll(RegExp(r'[\u00a0\u202f]'), ' ').contains(part)), what: 'no text containing « $part » any more');

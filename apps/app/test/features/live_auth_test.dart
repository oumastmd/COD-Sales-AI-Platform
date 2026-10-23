import 'dart:async';
import 'dart:io';

import 'package:cod_sales_app/app/app.dart';
import 'package:cod_sales_app/app/config.dart';
import 'package:cod_sales_app/data/auth/auth_repository.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/supabase/supabase_auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers.dart';

const _shop = ShopMembership(shopId: 's1', shopName: 'COD Agent', role: MemberRole.owner, email: 'salma@boutique.ma');

class _FakeAuth implements AuthRepository {
  final _changes = StreamController<ShopMembership?>.broadcast();
  AuthFailureKind? failWith;

  void emit(ShopMembership? m) => _changes.add(m);

  @override
  Stream<ShopMembership?> watchMembership() => _changes.stream;

  @override
  Future<void> signIn(String email, String password) async {
    final failure = failWith;
    if (failure != null) throw AuthFailure(failure);
    emit(_shop);
  }

  @override
  Future<void> signOut() async => emit(null);
}

const _live = AppConfig(dataSource: DataSource.live, supabaseUrl: 'http://x', supabasePublishableKey: 'k', apiUrl: 'http://y');

Future<void> _pumpLive(WidgetTester tester, _FakeAuth auth) async {
  tester.view.physicalSize = desktopSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appConfigProvider.overrideWithValue(_live), authRepositoryProvider.overrideWithValue(auth)],
      child: const CodApp(),
    ),
  );
  await settle(tester);
}

void main() {
  testWidgets('live: without a session every address leads to the sign-in, and the fields start empty', (tester) async {
    final auth = _FakeAuth();
    await _pumpLive(tester, auth);
    auth.emit(null);
    await settle(tester);
    expect(routeLocation(tester), '/connexion');
    expect(tester.widgetList<EditableText>(find.byType(EditableText)).map((f) => f.controller.text), everyElement(isEmpty));
  });

  testWidgets('live: a wrong password shows the error and stays on the sign-in', (tester) async {
    final auth = _FakeAuth()..failWith = AuthFailureKind.invalidCredentials;
    await _pumpLive(tester, auth);
    auth.emit(null);
    await settle(tester);
    await tapVisible(tester, find.text('Se connecter'));
    expect(find.text('Adresse e-mail ou mot de passe incorrect.'), findsOneWidget);
    expect(routeLocation(tester), '/connexion');
  });

  testWidgets('live: signing in opens the app, signing out leads back to the sign-in', (tester) async {
    final auth = _FakeAuth();
    await _pumpLive(tester, auth);
    auth.emit(null);
    await settle(tester);
    await tapVisible(tester, find.text('Se connecter'));
    expect(routeLocation(tester), '/');
    auth.emit(null);
    await settle(tester);
    expect(routeLocation(tester), '/connexion');
  });

  testWidgets('demo: no sign-in is asked for', (tester) async {
    await pumpCodApp(tester);
    expect(routeLocation(tester), '/');
  });

  group('SupabaseAuthRepository on the local stack', () {
    late SupabaseClient client;
    late bool reachable;

    setUpAll(() async {
      // The widget test binding blocks real HTTP; this group talks to the local stack.
      HttpOverrides.global = null;
      try {
        final socket = await Socket.connect('127.0.0.1', 54321, timeout: const Duration(seconds: 1));
        await socket.close();
        reachable = true;
      } on Object {
        reachable = false;
      }
      client = SupabaseClient(AppConfig.fromEnvironment().supabaseUrl, AppConfig.fromEnvironment().supabasePublishableKey);
    });

    tearDownAll(() => client.dispose());

    test('the demo account signs in, gets its shop and role, and signing out empties it', () async {
      if (!reachable) markTestSkipped('local Supabase is not running');
      final repository = SupabaseAuthRepository(client);
      final seen = <ShopMembership?>[];
      final done = Completer<void>();
      final sub = repository.watchMembership().listen((m) {
        seen.add(m);
        if (m != null && !done.isCompleted) done.complete();
      });
      await repository.signIn('salma@boutique.ma', 'motdepasse');
      await done.future.timeout(const Duration(seconds: 10));
      final shop = seen.whereType<ShopMembership>().first;
      expect(shop.shopName, isNotEmpty);
      expect(shop.role, MemberRole.owner);
      expect(shop.email, 'salma@boutique.ma');
      await repository.signOut();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(seen.last, isNull);
      unawaited(sub.cancel()); // cancelling waits for the SDK stream, which never ends
    });

    test('a wrong password is reported as invalid credentials', () async {
      if (!reachable) markTestSkipped('local Supabase is not running');
      await expectLater(
        SupabaseAuthRepository(client).signIn('salma@boutique.ma', 'faux'),
        throwsA(isA<AuthFailure>().having((e) => e.kind, 'kind', AuthFailureKind.invalidCredentials)),
      );
    });
  });
}

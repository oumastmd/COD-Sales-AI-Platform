// Audit (docs/14-app-audit): every screen, opened on the real data, on a phone and on a desktop, in French and in Arabic. A screen
// that throws on what the database really holds (a null, an unexpected shape), overflows or leaves a timer behind fails here.
import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/app/screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_harness.dart';

void main() {
  final suite = LiveSuite(withApi: true)..register();

  for (final (name, size) in [('desktop', const Size(1280, 800)), ('phone', const Size(390, 844))]) {
    for (final arabic in [false, true]) {
      suite.test('every screen opens on the real data: $name, ${arabic ? 'Arabic' : 'French'}', (tester, shop, other) async {
        final container = await shop.pump(tester, size: size, api: suite.api);
        if (arabic) container.read(localeProvider.notifier).set(const Locale('ar'));
        await live(tester);
        final order = (await db(tester, () => shop.client.from('orders').select('number').eq('is_sandbox', false).order('number', ascending: false).limit(1).single()))['number'];
        final product = (await db(tester, () => shop.client.from('products').select('id').limit(1).single()))['id'];
        final conversation = (await db(tester, () => shop.client.from('conversations').select('id').eq('is_sandbox', false).limit(1).single()))['id'];
        final router = container.read(routerProvider);
        final visited = <String>[];
        for (final screen in AppScreen.values.where((s) => !s.outsideShell)) {
          final id = switch (screen) {
            AppScreen.order => order,
            AppScreen.product => product,
            AppScreen.conversation => conversation,
            _ => null,
          };
          final location = screen.location(id);
          router.go(location);
          await live(tester, const Duration(milliseconds: 500));
          await live(tester, const Duration(milliseconds: 300));
          expect(routeLocation(tester), location, reason: 'the address of $screen');
          visited.add(location);
        }
        // The old address of the catalogue.
        router.go('/catalogue');
        await live(tester);
        expect(routeLocation(tester), '/produits');
        expect(visited.length, greaterThan(18));
      });
    }
  }
}

// Audit (docs/14-app-audit): Accueil on the real stack, with the API: the figures of the day against the database.
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/features/home/home_state.dart';
import 'package:cod_sales_app/ui/components/cod_button.dart';
import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_harness.dart';

void main() {
  final suite = LiveSuite(withApi: true)..register();

  suite.test('the orders of the day follow a new order once the server has counted it, and are never counted twice', (tester, shop, other) async {
    final api = suite.api!;
    final container = await shop.pump(tester, at: '/', api: api);
    await waitFor(tester, () => container.read(homeStateProvider) != null, what: 'the home figures');
    final startOfDay = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day).toUtc().toIso8601String();
    Future<List<dynamic>> todays() => shop.client.from('orders').select('total_dh').eq('is_sandbox', false).gte('created_at', startOfDay);
    expect(container.read(homeStateProvider)!.ordersToday, (await db(tester, todays)).length);

    // An order is entered by hand (today).
    container.read(routerProvider).go('/commandes');
    await waitForText(tester, 'Nouvelle');
    await tester.tap(find.widgetWithText(CodButton, 'Nouvelle'));
    await settle(tester);
    Finder field(String label) => find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.label == label), matching: find.byType(EditableText));
    await tester.enterText(field('Cliente'), 'Audit Accueil');
    await tester.enterText(field('Téléphone'), '0661234577');
    await tester.ensureVisible(find.text('Créer la commande'));
    await tester.tap(find.text('Créer la commande'));
    await waitFor(tester, () => find.byType(CodSheet).evaluate().isEmpty, what: 'the sheet to close');
    final trueNow = (await db(tester, todays)).length;
    // The server counts it at its next minute (here: now).
    await db(tester, () => adminSql("select app.refresh_shop_stats('${shop.shopId}')"));
    container.read(routerProvider).go('/');
    await waitFor(tester, () => container.read(homeStateProvider)!.ordersToday == trueNow, what: 'the home to show $trueNow order(s) today');
    await live(tester, const Duration(seconds: 1));
    expect(container.read(homeStateProvider)!.ordersToday, trueNow, reason: 'one more order today is one more on the home, not two');
  });

  suite.test('the figures of the day do not include yesterday\'s orders', (tester, shop, other) async {
    final api = suite.api!;
    // An order made yesterday (the seed ones are a week old).
    await db(tester, () => adminSql("update orders set created_at = now() - interval '1 day' where number = 1042"));
    try {
      final container = await shop.pump(tester, at: '/', api: api);
      await waitFor(tester, () => container.read(homeStateProvider) != null, what: 'the home figures');
      final server = await db(tester, () => adminSql("select coalesce((select orders from daily_stats where day = current_date), 0)"));
      expect(container.read(homeStateProvider)!.ordersToday, int.parse(server), reason: 'the home shows the server\'s count of the day: yesterday\'s order is not one of today');
    } finally {
      await db(tester, () => adminSql("update orders set created_at = (select created_at from orders where number = 1041) where number = 1042"));
    }
  });
}

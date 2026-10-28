// Audit (docs/14-app-audit): Validation and Commandes on the real stack, with the API (scripted model, fake Meta).
import 'package:cod_sales_app/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_api.dart';
import 'live_harness.dart';

const _customer = '212611002288';

void main() {
  final suite = LiveSuite(withApi: true)..register();

  /// Waits until the scripted model has used all its replies (the AI has answered).
  Future<void> modelAsked(WidgetTester tester, LiveApi api) async {
    final end = DateTime.now().add(const Duration(seconds: 25));
    while ((await db(tester, api.state))['repliesLeft'] != 0) {
      if (DateTime.now().isAfter(end)) fail('The model was never asked.');
      await live(tester, const Duration(milliseconds: 300));
    }
  }

  /// A customer orders a Bague Soleil dorée 54 through the agent (scripted); returns the order number and the variant row.
  Future<({int orderId, String variantId})> customerOrders(WidgetTester tester, LiveShop shop, LiveApi api, {String phone = _customer}) async {
    final variant = await db(tester, () => shop.client.from('variants').select('id, stock, products!inner(name)').eq('products.name', 'Bague Soleil').eq('option1', 'Doré').eq('option2', '54').single());
    final id = variant['id'] as String;
    final ref = 'v_${id.substring(0, 8)}';
    await db(tester, () async {
      await api.script([
        LiveApi.call('upsert_order_draft', {
          'items': [
            {'variant': ref, 'quantity': 1},
          ],
          'recipient_name': 'Salima Audit',
          'recipient_phone': '0662481973',
          'city_text': 'Agadir',
          'address': 'Hay Salam, n° 14',
        }),
        LiveApi.call('request_confirmation', {'question': 'واش نأكدو الطلب؟'}),
        LiveApi.say('هاك الملخص ديال الطلب، شوفو من فضلكم.'),
      ]);
      await api.customerWrites(phone, 'Je prends la Bague Soleil dorée en 54. Salima Audit, 0662481973, Hay Salam n° 14, Agadir.');
    });
    await modelAsked(tester, api);
    await db(tester, () async {
      await api.script([LiveApi.call('confirm_order', {}), LiveApi.say('شكرا بزاف! الطلب ديالكم تسجل.')]);
      await api.customerWrites(phone, 'Oui, je confirme.');
    });
    late Map<String, dynamic> order;
    final end = DateTime.now().add(const Duration(seconds: 20));
    while (true) {
      final rows = await db(tester, () => shop.client.from('orders').select('id, number, status').eq('status', 'to_validate').order('created_at', ascending: false).limit(1));
      if (rows.isNotEmpty && (rows.first['id'] != null)) {
        order = rows.first;
        final items = await db(tester, () => shop.client.from('order_items').select('variant_id').eq('order_id', order['id'] as String));
        if (items.any((i) => i['variant_id'] == id)) break;
      }
      if (DateTime.now().isAfter(end)) fail('The order never reached « À valider ».');
      await live(tester, const Duration(milliseconds: 300));
    }
    return (orderId: order['number'] as int, variantId: id);
  }

  suite.test('validate an order: the card goes, the customer is told, the stock falls; undo within 5 s gives it all back', (tester, shop, other) async {
    final api = suite.api!;
    final container = await shop.pump(tester, at: '/conversations', api: api);
    final made = await customerOrders(tester, shop, api);
    Future<int> stock() async => (await db(tester, () => shop.client.from('variants').select('stock').eq('id', made.variantId).single()))['stock'] as int;
    final stockBefore = await stock();
    Future<String> status() async => (await db(tester, () => shop.client.from('orders').select('status').eq('number', made.orderId).single()))['status'] as String;

    container.read(routerProvider).go('/validation?order=${made.orderId}');
    await waitForText(tester, '#${made.orderId} · confirmée par la cliente à l’instant');
    await tester.tap(find.text('Valider la commande'));
    await waitForText(tester, 'Commande validée. La cliente a été prévenue.');
    await waitForDb(tester, () async => (await shop.client.from('orders').select('status').eq('number', made.orderId).single())['status'], 'confirmed', what: 'the order confirmed');
    expect(await stock(), stockBefore - 1);
    expect((await db(tester, () => other.from('orders').select('status').eq('number', made.orderId).single()))['status'], 'confirmed');

    // Undo within the 5 seconds.
    await tester.tap(find.text('Annuler').last);
    await waitForText(tester, 'Validation annulée. La commande attend de nouveau.');
    await waitForDb(tester, () async => (await shop.client.from('orders').select('status').eq('number', made.orderId).single())['status'], 'to_validate', what: 'the order back to « À valider »');
    expect(await stock(), stockBefore, reason: 'undoing gives the stock back');
    expect(await status(), 'to_validate');
  });

  suite.test('cancel an order from the validation screen: it leaves the queue, the stock is untouched', (tester, shop, other) async {
    final api = suite.api!;
    final container = await shop.pump(tester, at: '/conversations', api: api);
    final made = await customerOrders(tester, shop, api, phone: '212611002299');
    Future<int> stock() async => (await db(tester, () => shop.client.from('variants').select('stock').eq('id', made.variantId).single()))['stock'] as int;
    final stockBefore = await stock();
    container.read(routerProvider).go('/validation?order=${made.orderId}');
    await waitForText(tester, '#${made.orderId} · confirmée par la cliente à l’instant');
    await tester.tap(find.text('Annuler la commande'));
    await waitForDb(tester, () async => (await shop.client.from('orders').select('status').eq('number', made.orderId).single())['status'], 'cancelled', what: 'the order cancelled');
    await waitForGone(tester, '#${made.orderId} · confirmée par la cliente à l’instant');
    expect(await stock(), stockBefore);
    expect((await db(tester, () => other.from('orders').select('status').eq('number', made.orderId).single()))['status'], 'cancelled');
  });
}

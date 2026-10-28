// Audit (docs/14-app-audit): Commandes on the real stack, with the API.
import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:cod_sales_app/ui/components/cod_button.dart';
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_harness.dart';

void main() {
  final suite = LiveSuite(withApi: true)..register();

  suite.test('an order moves on: next status, status sheet, courier; the history, the database and the second device follow', (tester, shop, other) async {
    final api = suite.api!;
    // A confirmed order of the demo shop (#1042).
    await shop.pump(tester, at: '/commandes/1042', api: api);
    await waitForText(tester, fr('Passer à « En préparation »'));
    Future<Map<String, dynamic>> read() => shop.client.from('orders').select('status, courier_id, order_events(kind, to_status)').eq('number', 1042).single();

    // The button of the next status.
    await tester.tap(find.text(fr('Passer à « En préparation »')));
    await waitForDb(tester, () async => (await read())['status'], 'preparing', what: 'the order in preparation');
    expect((await db(tester, () => other.from('orders').select('status').eq('number', 1042).single()))['status'], 'preparing');
    await waitForText(tester, fr('Passer à « Expédiée »'));

    // Choose the courier: one tap, the choice is marked, the history has its line.
    await tester.pump(const Duration(seconds: 4));
    final couriers = await db(tester, () => shop.client.from('couriers').select('id, name').order('created_at', ascending: true));
    final courierName = couriers.first['name'] as String;
    await tester.ensureVisible(find.text(courierName).first);
    await tester.tap(find.text(courierName).first);
    await waitForDb(tester, () async => (await read())['courier_id'], couriers.first['id'], what: 'the courier of the order');
    await waitForText(tester, fr('Livreur assigné : $courierName'));

    // The status sheet lists only what the server accepts from « En préparation ».
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.text('Changer le statut'));
    await settle(tester);
    final inSheet = find.byType(CodSheet);
    expect(find.descendant(of: inSheet, matching: find.text('Expédiée')), findsOneWidget);
    expect(find.descendant(of: inSheet, matching: find.text('Livrée')), findsNothing, reason: 'a preparing order cannot jump to delivered');
    await tester.tap(find.descendant(of: inSheet, matching: find.text('Reportée')));
    await waitForDb(tester, () async => (await read())['status'], 'postponed', what: 'the order postponed');
    await waitForText(tester, fr('#1042 · Reportée'));
  });

  suite.test('a manual order: one order for two quick taps, confirmed, with the customer and the number', (tester, shop, other) async {
    final api = suite.api!;
    await shop.pump(tester, at: '/commandes', api: api);
    await waitForText(tester, 'Nouvelle');
    final before = (await db(tester, () => shop.client.from('orders').select('id').eq('is_sandbox', false))).length;
    await tester.tap(find.widgetWithText(CodButton, 'Nouvelle'));
    await settle(tester);
    Finder field(String label) => find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.label == label), matching: find.byType(EditableText));
    await tester.enterText(field('Cliente'), 'Audit Manuelle');
    await tester.enterText(field('Téléphone'), '0661234599');
    await tester.ensureVisible(find.text('Créer la commande'));
    await tester.tap(find.text('Créer la commande'));
    await tester.tap(find.text('Créer la commande'), warnIfMissed: false);
    await waitFor(tester, () => find.byType(CodSheet).evaluate().isEmpty, what: 'the sheet to close');
    await live(tester, const Duration(seconds: 1));
    final rows = await db(tester, () => shop.client.from('orders').select('number, status, total_dh, customers(name, phone)').eq('is_sandbox', false).order('created_at', ascending: false).limit(3));
    expect((await db(tester, () => shop.client.from('orders').select('id').eq('is_sandbox', false))).length, before + 1, reason: 'two quick taps make one order');
    expect([rows.first['status'], (rows.first['customers'] as Map)['name'], (rows.first['customers'] as Map)['phone']], ['confirmed', 'Audit Manuelle', '+212661234599']);
  });
}

import 'package:cod_sales_app/data/mock/mock_store.dart';
import 'package:cod_sales_app/data/models/conversation.dart';
import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:flutter_test/flutter_test.dart';

/// The counts of the prototype (README and screens): the mock must start from the same data.
void main() {
  final db = MockStore();

  test('catalog: 8 jewels, 2 variants out of stock, 1 photo missing', () {
    final products = db.products.value;
    expect(products.length, 8);
    expect(products.fold(0, (n, p) => n + p.variants.length), 36);
    expect(products.fold(0, (n, p) => n + p.outOfStockCount), 2);
    expect(products.fold(0, (n, p) => n + p.missingPhotoCount), 1);
    expect(products.where((p) => p.bestSeller).map((p) => p.name), ['Bague Soleil']);
    expect(db.packs.value.length, 3);
    expect(db.offers.value.length, 3);
    expect(db.ads.value.length, 3);
  });

  test('6 cities served, Tiznit asked for but not in the table; 2 couriers', () {
    expect(db.cities.value.map((c) => c.name), ['Agadir', 'Casablanca', 'Marrakech', 'Rabat', 'Tanger', 'Fès']);
    expect(db.cities.value.where((c) => c.name == 'Tiznit'), isEmpty);
    expect(db.couriers.value.length, 2);
  });

  test('25 customers and 24 conversations (the 25th starts in the guided demo)', () {
    expect(db.customers.value.length, 25);
    final conversations = db.conversations.value;
    expect(conversations.length, 24);
    expect(conversations.where((c) => c.customerId == 'k1'), isEmpty);
    expect(conversations.fold(0, (n, c) => n + c.messages.length), 89);
    expect(conversations.expand((c) => c.messages).whereType<VoiceMessage>().length, 3);
    expect({for (final c in conversations) c.language}, ConversationLanguage.values.toSet());
    expect(conversations.where((c) => c.unread > 0).length, 3);
    expect(conversations.first.id, 'c12');
  });

  test('30 orders on the 12 statuses; 3 to validate', () {
    final orders = db.orders.value;
    expect(orders.length, 30);
    expect({for (final o in orders) o.status}, OrderStatus.values.toSet());
    expect(orders.where((o) => o.status == OrderStatus.toValidate).map((o) => o.id), [1045, 1044, 1043]);
    expect(orders.first.id, 1048);
    expect(orders.last.id, 1019);
  });

  test('4 questions of the AI, 3 requests for a human, 7 learned answers, 5 banned phrases', () {
    expect(db.escalations.value.map((e) => e.reason.name), ['complaint', 'city', 'blocked', 'unknown']);
    expect(db.humanRequests.value.where((h) => !h.done).length, 3);
    expect(db.learned.value.length, 7);
    expect(db.rules.value.banned.length, 5);
  });

  test('30 days of costs, from 22/09 to today', () {
    final ledger = db.costs.value;
    expect(ledger.days.length, 30);
    expect(ledger.days.first.date, DateTime.utc(2026, 9, 22));
    expect(ledger.today.date, DateTime.utc(2026, 10, 21));
    expect(ledger.today.total, 24.3);
    expect(ledger.monthDays.length, 21);
    expect(db.activity.value.length, 5);
  });
}

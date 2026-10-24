import 'package:cod_sales_app/data/models/customer.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/models/product.dart';
import 'package:cod_sales_app/features/couriers/order_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the courier file has a header and one line per order, quoted where needed', () {
    const customer = Customer(id: 'k1', name: 'Karim Alaoui', city: 'Agadir', phone: '+212663000003', avatarHue: 1);
    final order = Order(
      id: 1001,
      customerId: 'k1',
      items: const [OrderItem(productId: 'p1', metal: Metal.silver, size: '54')],
      status: OrderStatus.confirmed,
      createdAt: DateTime.utc(2026, 10, 24),
      address: 'Hay Salam, rue 5 n° 12',
      fee: 19,
      total: 158,
      aiCost: 0,
      events: const [],
    );
    final product = Product(
      id: 'p1',
      name: 'Bague Soleil',
      category: ProductCategory.ring,
      price: 139,
      description: '',
      altNames: const [],
      points: const [],
      metals: const [Metal.silver],
      variants: const [],
    );
    final csv = ordersTable([order], {'k1': customer}, {'p1': product});
    expect(csv.split('\r\n'), [
      'N°,Cliente,Téléphone,Ville,Adresse,Articles,Total à encaisser (DH)',
      '1001,Karim Alaoui,+212663000003,Agadir,"Hay Salam, rue 5 n° 12",1 × Bague Soleil Argenté 54,158',
    ]);
    expect(ordersTable([order], {'k1': customer}, {'p1': product}, separator: ';').split('\r\n')[1], contains('Hay Salam, rue 5 n° 12;'));
  });
}

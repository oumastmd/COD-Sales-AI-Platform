import '../../data/models/customer.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';

const _finish = {Metal.gold: 'Doré', Metal.silver: 'Argenté', Metal.rose: 'Or rose'};

/// The file given to the courier: one line per order, with what is needed to deliver and collect (number, customer, phone, city,
/// address, jewels, amount to collect). [separator] is `,` for CSV and `;` for the « Excel » file (French Excel reads `;`).
String ordersTable(List<Order> orders, Map<String, Customer> customers, Map<String, Product> products, {String separator = ','}) {
  String cell(String value) {
    final needsQuotes = value.contains(separator) || value.contains('"') || value.contains('\n');
    return needsQuotes ? '"${value.replaceAll('"', '""')}"' : value;
  }

  String jewels(Order order) => [
    for (final item in order.items) '${item.quantity} × ${products[item.productId]?.name ?? item.productId} ${_finish[item.metal] ?? item.metal.name}${item.size == null ? '' : ' ${item.size}'}',
  ].join(' + ');

  final lines = [
    ['N°', 'Cliente', 'Téléphone', 'Ville', 'Adresse', 'Articles', 'Total à encaisser (DH)'],
    for (final order in orders)
      [
        '${order.id}',
        customers[order.customerId]?.name ?? '',
        customers[order.customerId]?.phone ?? '',
        customers[order.customerId]?.city ?? '',
        order.address ?? '',
        jewels(order),
        '${order.total}',
      ],
  ];
  return lines.map((line) => line.map(cell).join(separator)).join('\r\n');
}

import '../../core/formats.dart';
import '../models/customer.dart';
import '../repositories/customer_repository.dart';
import 'supabase_support.dart';

Customer customerFromRow(Row row) => Customer(
  id: row['id'] as String,
  name: row['name'] as String,
  city: (row['city'] as String?) ?? '',
  phone: formatPhone((row['phone'] as String?) ?? ''),
  avatarHue: row['avatar_hue'] as int,
);

class SupabaseCustomerRepository implements CustomerRepository {
  SupabaseCustomerRepository(this._scope);

  final ShopScope _scope;

  @override
  Stream<List<Customer>> watchCustomers() => watchQuery(_scope, ['customers'], () async {
    final rows = await _scope.client.from('customers').select().eq('is_sandbox', false).order('created_at', ascending: true).order('id', ascending: true);
    return [for (final row in rows) customerFromRow(row)];
  });
}

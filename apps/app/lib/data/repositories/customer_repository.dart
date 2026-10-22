import '../models/customer.dart';

abstract interface class CustomerRepository {
  Stream<List<Customer>> watchCustomers();
}

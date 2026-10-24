import '../auth/auth_repository.dart';

/// Demo mode: nobody really signs in. The seller is always « in », with the demo shop.
class MockAuthRepository implements AuthRepository {
  static const _membership = ShopMembership(shopId: 'demo', shopName: 'COD Agent', role: MemberRole.owner, email: 'salma@boutique.ma', displayName: 'Salma');

  @override
  Stream<ShopMembership?> watchMembership() => Stream.value(_membership);

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> signOut() async {}
}

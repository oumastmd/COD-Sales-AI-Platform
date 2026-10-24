/// The role of a member of the shop (`member_role`).
enum MemberRole { owner, admin, agent }

/// The shop the signed-in seller works for, and what they may do in it.
class ShopMembership {
  const ShopMembership({required this.shopId, required this.shopName, required this.role, required this.email, this.displayName = ''});

  final String shopId;
  final String shopName;
  final MemberRole role;
  final String email;

  /// How the seller is greeted on the home screen; empty when the account has no name.
  final String displayName;
}

/// Why a sign-in failed, in terms the sign-in screen can show.
enum AuthFailureKind { invalidCredentials, offline, noShop, other }

class AuthFailure implements Exception {
  const AuthFailure(this.kind);

  final AuthFailureKind kind;

  @override
  String toString() => 'AuthFailure($kind)';
}

/// Who is signed in. Screens never see Supabase: they watch [membership] and call [signIn] / [signOut].
abstract interface class AuthRepository {
  /// The shop of the signed-in seller; null when nobody is signed in. Emits again on sign-in and sign-out.
  Stream<ShopMembership?> watchMembership();

  Future<void> signIn(String email, String password);

  Future<void> signOut();
}

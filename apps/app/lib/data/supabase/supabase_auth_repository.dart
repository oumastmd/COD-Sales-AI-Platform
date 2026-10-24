import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_repository.dart';

/// Live mode: the seller's Supabase account. The session is kept by the SDK between two openings.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  Stream<ShopMembership?> watchMembership() async* {
    // The SDK first emits the stored session (or none), then every sign-in, token refresh and sign-out.
    String? lastUser;
    ShopMembership? last;
    await for (final change in _client.auth.onAuthStateChange) {
      final session = change.session;
      if (session == null) {
        lastUser = null;
        last = null;
        yield null;
        continue;
      }
      // A token refresh does not change who is signed in: do not read the shop again.
      if (session.user.id == lastUser && last != null) continue;
      try {
        last = await _loadMembership(session);
        lastUser = session.user.id;
        yield last;
      } on AuthFailure {
        // Signed in but in no shop: the app has nothing to show.
        await _client.auth.signOut();
      }
    }
  }

  Future<ShopMembership> _loadMembership(Session session) async {
    final user = session.user;
    // The event can arrive before the client has stored the new session: use its token explicitly, or the
    // request goes out anonymous and the row-level security shows no shop at all.
    _client.rest.setAuth(session.accessToken);
    final rows = await _client.from('shop_members').select('shop_id, role, shops(name)').eq('user_id', user.id).limit(1);
    if (rows.isEmpty) throw const AuthFailure(AuthFailureKind.noShop);
    final row = rows.first;
    return ShopMembership(
      shopId: row['shop_id'] as String,
      shopName: (row['shops'] as Map<String, dynamic>)['name'] as String,
      role: MemberRole.values.byName(row['role'] as String),
      email: user.email ?? '',
      displayName: (user.userMetadata?['display_name'] as String?)?.trim() ?? '',
    );
  }

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _client.auth.signInWithPassword(email: email.trim(), password: password);
    } on AuthRetryableFetchException {
      throw const AuthFailure(AuthFailureKind.offline);
    } on AuthException catch (e) {
      throw AuthFailure(e.code == 'invalid_credentials' ? AuthFailureKind.invalidCredentials : AuthFailureKind.other);
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}

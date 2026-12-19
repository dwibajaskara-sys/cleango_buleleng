import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../models/profile.dart';

abstract interface class AuthDataSource {
  Future<Session?> getCurrentSession();

  Future<Session?> signInWithPassword(String email, String password);

  Future<Session?> signUpPelanggan({
    required String nama,
    required String noHp,
    required String email,
    required String password,
  });

  Future<Profile?> getProfile(String uid);
}

class AuthRepository implements AuthDataSource {
  AuthRepository({SupabaseClient Function()? clientProvider})
    : _clientProvider = clientProvider ?? _defaultClientProvider;

  final SupabaseClient Function() _clientProvider;

  SupabaseClient get _client => _clientProvider();

  static SupabaseClient _defaultClientProvider() => AppSupabase.client;

  @override
  Future<Session?> getCurrentSession() async => _client.auth.currentSession;

  @override
  Future<Session?> signInWithPassword(String email, String password) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    return response.session;
  }

  @override
  Future<Session?> signUpPelanggan({
    required String nama,
    required String noHp,
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'role': 'pelanggan', 'nama': nama, 'no_hp': noHp},
    );
    return response.session;
  }

  @override
  Future<Profile?> getProfile(String uid) async {
    try {
      final row = await _client
          .from('profiles')
          .select(
            'id, role, nama, is_verified, is_online, is_suspended, '
            'rating_rata, created_at',
          )
          .eq('id', uid)
          .maybeSingle();
      if (row == null) {
        return null;
      }

      try {
        return Profile.fromJson(row);
      } on FormatException {
        return null;
      }
    } on AuthException catch (error) {
      if (_isInvalidSession(error)) {
        return null;
      }
      rethrow;
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST301') {
        return null;
      }
      rethrow;
    }
  }

  bool _isInvalidSession(AuthException error) =>
      error is! AuthRetryableFetchException &&
      (error.code == 'invalid_jwt' ||
          error.code == 'session_not_found' ||
          error.statusCode == '401');
}

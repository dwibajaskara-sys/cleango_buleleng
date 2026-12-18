import 'package:supabase_flutter/supabase_flutter.dart';

import 'env.dart';

abstract final class AppSupabase {
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) {
      return;
    }

    Env.validateSupabaseConfig();
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
    _isInitialized = true;
  }

  static SupabaseClient get client {
    if (!_isInitialized) {
      throw StateError(
        'Supabase belum diinisialisasi. Panggil AppSupabase.initialize() '
        'sebelum mengakses client.',
      );
    }

    return Supabase.instance.client;
  }
}

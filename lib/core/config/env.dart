abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static void validateSupabaseConfig({String? url, String? anonKey}) {
    final resolvedUrl = url ?? supabaseUrl;
    final resolvedAnonKey = anonKey ?? supabaseAnonKey;

    if (resolvedUrl.trim().isEmpty || resolvedAnonKey.trim().isEmpty) {
      throw StateError(
        'Konfigurasi Supabase belum lengkap. Isi SUPABASE_URL dan '
        'SUPABASE_ANON_KEY di dart_defines.json, lalu jalankan aplikasi '
        'dengan --dart-define-from-file=dart_defines.json.',
      );
    }

    final uri = Uri.tryParse(resolvedUrl);

    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw const FormatException(
        'SUPABASE_URL harus berupa URL HTTP atau HTTPS yang valid.',
      );
    }
  }
}

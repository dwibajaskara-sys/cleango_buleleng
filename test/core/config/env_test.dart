import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/core/config/env.dart';

void main() {
  group('Env', () {
    test(
      'returns raw compile-time configuration values without validating',
      () {
        expect(Env.supabaseUrl, String.fromEnvironment('SUPABASE_URL'));
        expect(
          Env.supabaseAnonKey,
          String.fromEnvironment('SUPABASE_ANON_KEY'),
        );
      },
    );

    test('rejects missing Supabase configuration', () {
      expect(
        () => Env.validateSupabaseConfig(url: '', anonKey: ''),
        throwsStateError,
      );
    });

    test('rejects a malformed Supabase URL', () {
      expect(
        () => Env.validateSupabaseConfig(
          url: 'bukan-url',
          anonKey: 'anon-test-key',
        ),
        throwsFormatException,
      );
    });

    test('accepts a valid HTTP or HTTPS endpoint', () {
      expect(
        () => Env.validateSupabaseConfig(
          url: 'https://project.example',
          anonKey: 'anon-test-key',
        ),
        returnsNormally,
      );
      expect(
        () => Env.validateSupabaseConfig(
          url: 'http://localhost:54321',
          anonKey: 'anon-test-key',
        ),
        returnsNormally,
      );
    });
  });
}

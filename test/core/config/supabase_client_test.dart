import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/core/config/supabase_client.dart';

void main() {
  test('does not expose a client before initialization', () {
    expect(() => AppSupabase.client, throwsStateError);
  });
}

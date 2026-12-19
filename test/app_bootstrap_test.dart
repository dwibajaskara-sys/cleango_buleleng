import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/main.dart' show prepareCleanGoApp;

void main() {
  testWidgets('skips Supabase and shows a generic warning without config', (
    tester,
  ) async {
    var initialized = false;
    final app = await prepareCleanGoApp(
      supabaseUrl: '',
      supabaseAnonKey: '',
      initializeSupabase: () async => initialized = true,
    );

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    expect(initialized, isFalse);
    expect(find.text('CleanGo Buleleng'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.textContaining('Supabase belum dikonfigurasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('initializes configured Supabase through a test callback', (
    tester,
  ) async {
    var initialized = false;
    final app = await prepareCleanGoApp(
      supabaseUrl: 'https://test.example',
      supabaseAnonKey: 'test-key',
      initializeSupabase: () async => initialized = true,
    );

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    expect(initialized, isTrue);
    expect(find.text('CleanGo Buleleng'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.textContaining('Supabase belum dikonfigurasi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows only the generic warning when initialization fails', (
    tester,
  ) async {
    final app = await prepareCleanGoApp(
      supabaseUrl: 'https://test.example',
      supabaseAnonKey: 'test-key',
      initializeSupabase: () async {
        throw StateError('initialization failed');
      },
    );

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    expect(find.text('CleanGo Buleleng'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.textContaining('Supabase belum dikonfigurasi'), findsOneWidget);
    expect(find.textContaining('initialization failed'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

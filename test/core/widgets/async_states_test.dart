import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/core/widgets/empty_state.dart';
import 'package:cleango_buleleng/core/widgets/error_state.dart';
import 'package:cleango_buleleng/core/widgets/loading_state.dart';
import 'package:cleango_buleleng/core/widgets/offline_banner.dart';
import 'package:cleango_buleleng/core/widgets/refresh_button.dart';

void main() {
  group('Reusable state widgets', () {
    testWidgets('shows a loading indicator and Indonesian label', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoadingState()));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memuat...'), findsOneWidget);
    });

    testWidgets('retries after an error', (tester) async {
      var retried = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ErrorState(
            message: 'Gagal memuat data',
            onRetry: () => retried = true,
          ),
        ),
      );
      await tester.tap(find.text('Coba Lagi'));

      expect(retried, isTrue);
    });

    testWidgets('shows the offline message', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: OfflineBanner()));

      expect(find.text('Anda sedang offline'), findsOneWidget);
    });

    testWidgets('disables refresh while a refresh is in progress', (
      tester,
    ) async {
      var refreshed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              actions: [
                RefreshButton(
                  isLoading: true,
                  onPressed: () => refreshed = true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.byType(RefreshButton));

      expect(refreshed, isFalse);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows an empty state and optional action', (tester) async {
      var actionPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: EmptyState(
            icon: Icons.inbox_outlined,
            title: 'Belum ada pesanan',
            message: 'Pesanan Anda akan tampil di sini.',
            actionLabel: 'Muat ulang',
            onAction: () => actionPressed = true,
          ),
        ),
      );
      await tester.tap(find.text('Muat ulang'));

      expect(find.text('Belum ada pesanan'), findsOneWidget);
      expect(actionPressed, isTrue);
    });

    test('requires both empty-state action label and callback', () {
      expect(
        () => EmptyState(
          icon: Icons.inbox_outlined,
          title: 'Belum ada pesanan',
          message: 'Pesanan Anda akan tampil di sini.',
          actionLabel: 'Muat ulang',
        ),
        throwsAssertionError,
      );
    });
  });
}

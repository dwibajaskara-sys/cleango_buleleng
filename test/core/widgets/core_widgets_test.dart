import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/core/widgets/app_bottom_sheet.dart';
import 'package:cleango_buleleng/core/widgets/app_button.dart';
import 'package:cleango_buleleng/core/widgets/app_dialog.dart';
import 'package:cleango_buleleng/core/widgets/app_snackbar.dart';
import 'package:cleango_buleleng/core/widgets/app_text_field.dart';
import 'package:cleango_buleleng/core/widgets/order_card.dart';
import 'package:cleango_buleleng/core/widgets/role_badge.dart';
import 'package:cleango_buleleng/core/widgets/status_badge.dart';
import 'package:cleango_buleleng/models/order.dart';
import 'package:cleango_buleleng/models/profile.dart';

void main() {
  group('StatusBadge', () {
    const labels = {
      OrderStatus.menungguMitra: 'Menunggu mitra',
      OrderStatus.diambilMitra: 'Diambil mitra',
      OrderStatus.menujuLokasi: 'Menuju lokasi',
      OrderStatus.dikerjakan: 'Sedang dikerjakan',
      OrderStatus.menungguPembayaran: 'Menunggu pembayaran',
      OrderStatus.selesai: 'Selesai',
      OrderStatus.dibatalkanPelanggan: 'Dibatalkan pelanggan',
      OrderStatus.kedaluwarsa: 'Kedaluwarsa',
      OrderStatus.dispute: 'Dalam sengketa',
    };

    testWidgets('shows a label for each persisted order status', (
      tester,
    ) async {
      for (final entry in labels.entries) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: StatusBadge(status: entry.key)),
          ),
        );

        expect(find.text(entry.value), findsOneWidget);
        expect(find.byType(Icon), findsOneWidget);
      }
    });

    testWidgets('shows a safe fallback for an unknown status', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: StatusBadge.unknown())),
      );

      expect(find.text('Status tidak dikenal'), findsOneWidget);
      expect(find.byIcon(Icons.help_outline), findsOneWidget);
    });
  });

  group('OrderCard', () {
    testWidgets('calls onTap and ellipsizes long service names at 1.3 scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 288,
                  child: OrderCard(
                    status: OrderStatus.menungguMitra,
                    formattedDate: '18 Des 2026',
                    serviceName:
                        'Layanan kebersihan dengan nama yang sangat panjang '
                        'untuk memastikan kartu tidak meluap',
                    formattedPrice: 'Rp60.000',
                    showDistance: true,
                    formattedDistance: '2,4 km',
                    onTap: () => tapped = true,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(OrderCard));
      expect(tapped, isTrue);
    });

    testWidgets('hides distance when showDistance is false', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderCard(
              status: OrderStatus.selesai,
              formattedDate: '18 Des 2026',
              serviceName: 'Bersih Kost',
              formattedPrice: 'Rp60.000',
              showDistance: false,
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.text('2,4 km'), findsNothing);
      expect(find.byIcon(Icons.location_on_outlined), findsNothing);
    });
  });

  group('Reusable action widgets', () {
    testWidgets('does not invoke AppButton while loading', (tester) async {
      var pressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Simpan',
              isLoading: true,
              onPressed: () => pressed = true,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(ElevatedButton));

      expect(pressed, isFalse);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows FormField validation errors with an icon', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: AppTextField(
                label: 'Nama',
                validator: (value) =>
                    value == null || value.isEmpty ? 'Nama wajib diisi' : null,
              ),
            ),
          ),
        ),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();

      expect(find.text('Nama wajib diisi'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('returns true when the dialog action is confirmed', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SizedBox())),
      );

      final result = AppDialog.show(
        context: tester.element(find.byType(Scaffold)),
        title: 'Batalkan pesanan?',
        message: 'Pesanan akan dibatalkan.',
        confirmLabel: 'Batalkan',
        isDanger: true,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batalkan'));

      expect(await result, isTrue);
    });

    testWidgets('shows bottom-sheet title and content', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => AppBottomSheet.show<void>(
                  context: context,
                  title: 'Pilih layanan',
                  child: const Text('Daftar pilihan'),
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih layanan'), findsOneWidget);
      expect(find.text('Daftar pilihan'), findsOneWidget);
    });

    testWidgets('shows success feedback through ScaffoldMessenger', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => AppSnackBar.showSuccess(context, 'Tersimpan'),
                child: const Text('Tampilkan'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tampilkan'));
      await tester.pump();

      expect(find.text('Tersimpan'), findsOneWidget);
    });

    testWidgets('hides RoleBadge for customers', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: RoleBadge(role: ProfileRole.pelanggan)),
        ),
      );

      expect(find.byType(RoleBadge), findsOneWidget);
      expect(find.text('Pelanggan'), findsNothing);
      expect(find.text('Mitra'), findsNothing);
      expect(find.text('Admin'), findsNothing);
    });
  });
}

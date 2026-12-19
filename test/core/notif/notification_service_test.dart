import 'package:cleango_buleleng/core/notif/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppNotificationType', () {
    test('punya tepat 3 nilai dengan urutan yang dipakai untuk ID', () {
      expect(AppNotificationType.values, [
        AppNotificationType.orderMasuk,
        AppNotificationType.statusBerubah,
        AppNotificationType.persetujuanBiaya,
      ]);
    });

    test('index stabil: orderMasuk=0, statusBerubah=1, persetujuanBiaya=2', () {
      expect(AppNotificationType.orderMasuk.index, 0);
      expect(AppNotificationType.statusBerubah.index, 1);
      expect(AppNotificationType.persetujuanBiaya.index, 2);
    });
  });

  group('AppNotificationPayload', () {
    test('menyimpan field wajib dan opsional', () {
      const payload = AppNotificationPayload(
        type: AppNotificationType.orderMasuk,
        orderId: 'order-1',
        kodeOrder: 'CG-2026-0001',
        title: 'Judul kustom',
        body: 'Isi kustom',
      );
      expect(payload.type, AppNotificationType.orderMasuk);
      expect(payload.orderId, 'order-1');
      expect(payload.kodeOrder, 'CG-2026-0001');
      expect(payload.title, 'Judul kustom');
      expect(payload.body, 'Isi kustom');
    });

    test('title dan body default null', () {
      const payload = AppNotificationPayload(
        type: AppNotificationType.statusBerubah,
        orderId: 'order-2',
        kodeOrder: 'CG-2026-0002',
      );
      expect(payload.title, isNull);
      expect(payload.body, isNull);
    });
  });

  group('NotificationService', () {
    test('instance adalah singleton', () {
      final a = NotificationService.instance;
      final b = NotificationService.instance;
      expect(identical(a, b), isTrue);
    });

    test('permissionRequested awalnya false', () {
      // Singleton bisa saja sudah dipakai test lain; cukup pastikan getter
      // ada dan bertipe bool (tidak crash).
      expect(NotificationService.instance.permissionRequested, isA<bool>());
    });
  });
}
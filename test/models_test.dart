import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/models/order.dart';
import 'package:cleango_buleleng/models/profile.dart';
import 'package:cleango_buleleng/models/service.dart';

void main() {
  group('Model JSON validation', () {
    test('rejects draft and non-persisted mitra cancellation statuses', () {
      expect(() => OrderStatus.fromJson('draft'), throwsFormatException);
      expect(
        () => OrderStatus.fromJson('dibatalkan_mitra'),
        throwsFormatException,
      );
    });

    test('rejects null for a required profile field', () {
      expect(() => Profile.fromJson({'id': null}), throwsA(isA<TypeError>()));
    });

    test('converts database numeric and UTC timestamp values', () {
      final service = Service.fromJson({
        'id': 'service-id',
        'nama': 'Bersih Kost',
        'tarif_dasar': 60000.0,
        'satuan': 'per_order',
        'aktif': true,
        'created_at': '2026-12-18T12:00:00+08:00',
      });

      expect(service.tarifDasar, 60000);
      expect(service.createdAt.isUtc, isTrue);
      expect(service.toJson()['tarif_dasar'], 60000);
    });
  });
}

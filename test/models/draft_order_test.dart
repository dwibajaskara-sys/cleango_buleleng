import 'package:cleango_buleleng/models/draft_order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('round-trips an order draft including kecamatan and add-ons', () {
    final scheduledAt = DateTime.utc(2026, 12, 20, 3);
    final savedAt = DateTime.utc(2026, 12, 19, 4);
    final draft = DraftOrder(
      userId: 'customer-1',
      serviceId: 'service-1',
      alamat: 'Jl. Udayana No. 1',
      kecamatan: 'Buleleng',
      lat: -8.1167,
      lng: 115.0908,
      jadwal: scheduledAt,
      catatan: 'Hubungi saat tiba',
      faktorSatuan: 2,
      addonIds: const ['addon-1', 'addon-2'],
      fotoLokasiPath: '/documents/order-photo.jpg',
      updatedAt: savedAt,
    );

    final restored = DraftOrder.fromDatabaseRow(
      draft.toDatabaseRow(savedAt: savedAt),
    );

    expect(restored.userId, draft.userId);
    expect(restored.serviceId, draft.serviceId);
    expect(restored.alamat, draft.alamat);
    expect(restored.kecamatan, draft.kecamatan);
    expect(restored.lat, draft.lat);
    expect(restored.lng, draft.lng);
    expect(restored.jadwal, scheduledAt);
    expect(restored.catatan, draft.catatan);
    expect(restored.faktorSatuan, draft.faktorSatuan);
    expect(restored.addonIds, draft.addonIds);
    expect(restored.fotoLokasiPath, draft.fotoLokasiPath);
    expect(restored.updatedAt, savedAt);
  });

  test('rejects malformed add-on data instead of hiding draft corruption', () {
    expect(
      () => DraftOrder.fromDatabaseRow({
        'user_id': 'customer-1',
        'addon_ids': '["addon-1", 2]',
      }),
      throwsFormatException,
    );
  });
}

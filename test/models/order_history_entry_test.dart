import 'package:cleango_buleleng/models/order.dart';
import 'package:cleango_buleleng/models/order_history_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('round-trips a minimal history entry through the SQLite cache row', () {
    final entry = OrderHistoryEntry(
      order: _order(),
      serviceName: 'Bersih Rumah',
    );
    final row = entry.toCacheRow(
      userId: 'pelanggan-id',
      cachedAt: DateTime.utc(2026, 12, 19),
    );
    final restored = OrderHistoryEntry.fromCacheRow(row);

    expect(row['user_id'], 'pelanggan-id');
    expect(restored.order, isNull);
    expect(restored.orderId, entry.orderId);
    expect(restored.status, entry.status);
    expect(restored.estimasiHarga, entry.estimasiHarga);
    expect(restored.serviceName, 'Bersih Rumah');
    expect(row['payload_json'], '{"estimasi_harga":100000}');
    expect(row['payload_json'], isNot(contains('Alamat pelanggan')));
  });

  test('reads the joined service name from Supabase relationship data', () {
    final row = _order().toJson()..['services'] = {'nama': 'Bersih Rumah'};
    final entry = OrderHistoryEntry.fromSupabaseRow(row);

    expect(entry.order?.id, 'order-id');
    expect(entry.serviceName, 'Bersih Rumah');
  });
}

Order _order() => Order(
  id: 'order-id',
  kodeOrder: 'CG-2026-0018',
  pelangganId: 'pelanggan-id',
  mitraId: 'mitra-id',
  serviceId: 'service-id',
  alamat: 'Alamat pelanggan',
  kecamatan: 'Buleleng',
  lat: -8.1,
  lng: 115.1,
  jarakPusatKm: 1,
  fotoLokasiUrl: 'foto.jpg',
  jadwal: DateTime.utc(2026, 12, 20),
  faktorSatuan: 1,
  estimasiHarga: 100000,
  biayaJarak: 10000,
  hargaFinal: 110000,
  biayaTambahan: 0,
  persetujuanBiaya: FeeApproval.tidakAda,
  status: OrderStatus.selesai,
  createdAt: DateTime.utc(2026, 12, 18),
  updatedAt: DateTime.utc(2026, 12, 19),
);

import 'dart:convert';

import 'order.dart';

class OrderHistoryEntry {
  OrderHistoryEntry({required Order order, required this.serviceName})
    : order = order,
      orderId = order.id,
      kodeOrder = order.kodeOrder,
      status = order.status,
      jadwal = order.jadwal,
      estimasiHarga = order.estimasiHarga,
      hargaFinal = order.hargaFinal,
      createdAt = order.createdAt;

  const OrderHistoryEntry._({
    required this.order,
    required this.orderId,
    required this.kodeOrder,
    required this.status,
    required this.jadwal,
    required this.estimasiHarga,
    required this.hargaFinal,
    required this.createdAt,
    required this.serviceName,
  });

  final Order? order;
  final String orderId;
  final String kodeOrder;
  final OrderStatus status;
  final DateTime jadwal;
  final int estimasiHarga;
  final int hargaFinal;
  final DateTime createdAt;
  final String serviceName;

  factory OrderHistoryEntry.fromSupabaseRow(Map<String, dynamic> row) {
    final serviceName = _serviceName(row['services']);
    final order = Order.fromJson(row);
    return OrderHistoryEntry(
      order: order,
      serviceName: serviceName ?? 'Layanan tidak tersedia',
    );
  }

  factory OrderHistoryEntry.fromCacheRow(Map<String, Object?> row) {
    final payload = jsonDecode(row['payload_json'] as String);
    if (payload is! Map) {
      throw const FormatException('Data pesanan cache tidak valid.');
    }

    final serviceName = row['layanan_nama'] as String?;
    final schedule = row['jadwal'] as String;
    final createdAt = row['created_at'] as String;
    return OrderHistoryEntry._(
      order: null,
      orderId: row['order_id'] as String,
      kodeOrder: row['kode_order'] as String,
      status: OrderStatus.fromJson(row['status']),
      jadwal: DateTime.parse(schedule).toUtc(),
      estimasiHarga: (payload['estimasi_harga'] as num).toInt(),
      hargaFinal: (row['harga_final'] as num).toInt(),
      createdAt: DateTime.parse(createdAt).toUtc(),
      serviceName: serviceName ?? 'Layanan tidak tersedia',
    );
  }

  Map<String, Object?> toCacheRow({
    required String userId,
    required DateTime cachedAt,
  }) => {
    'order_id': orderId,
    'user_id': userId,
    'kode_order': kodeOrder,
    'layanan_nama': serviceName,
    'status': status.toJson(),
    'jadwal': jadwal.toUtc().toIso8601String(),
    'harga_final': hargaFinal,
    'created_at': createdAt.toUtc().toIso8601String(),
    'payload_json': jsonEncode({'estimasi_harga': estimasiHarga}),
    'cached_at': cachedAt.toUtc().toIso8601String(),
  };

  static String? _serviceName(Object? services) {
    if (services is Map) {
      return services['nama'] as String?;
    }
    if (services is List && services.isNotEmpty && services.first is Map) {
      return (services.first as Map)['nama'] as String?;
    }
    return null;
  }
}

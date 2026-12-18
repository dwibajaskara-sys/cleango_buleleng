import 'order.dart';

class OrderPublic {
  const OrderPublic({
    required this.id,
    required this.kodeOrder,
    required this.serviceId,
    required this.kecamatan,
    required this.jarakPusatKm,
    required this.jadwal,
    required this.estimasiHarga,
    required this.status,
    this.kedaluwarsaAt,
  });

  final String id;
  final String kodeOrder;
  final String serviceId;
  final String kecamatan;
  final double jarakPusatKm;
  final DateTime jadwal;
  final int estimasiHarga;
  final OrderStatus status;
  final DateTime? kedaluwarsaAt;

  factory OrderPublic.fromJson(Map<String, dynamic> json) => OrderPublic(
    id: json['id'] as String,
    kodeOrder: json['kode_order'] as String,
    serviceId: json['service_id'] as String,
    kecamatan: json['kecamatan'] as String,
    jarakPusatKm: (json['jarak_pusat_km'] as num).toDouble(),
    jadwal: DateTime.parse(json['jadwal'] as String).toUtc(),
    estimasiHarga: (json['estimasi_harga'] as num).toInt(),
    status: OrderStatus.fromJson(json['status']),
    kedaluwarsaAt: (json['kedaluwarsa_at'] as String?) == null
        ? null
        : DateTime.parse(json['kedaluwarsa_at'] as String).toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kode_order': kodeOrder,
    'service_id': serviceId,
    'kecamatan': kecamatan,
    'jarak_pusat_km': jarakPusatKm,
    'jadwal': jadwal.toUtc().toIso8601String(),
    'estimasi_harga': estimasiHarga,
    'status': status.toJson(),
    'kedaluwarsa_at': kedaluwarsaAt?.toUtc().toIso8601String(),
  };
}

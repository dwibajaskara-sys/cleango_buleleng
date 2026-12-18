class Order {
  const Order({
    required this.id,
    required this.kodeOrder,
    required this.pelangganId,
    this.mitraId,
    required this.serviceId,
    required this.alamat,
    required this.kecamatan,
    required this.lat,
    required this.lng,
    required this.jarakPusatKm,
    this.jarakMitraKm,
    required this.fotoLokasiUrl,
    required this.jadwal,
    this.catatan,
    required this.faktorSatuan,
    required this.estimasiHarga,
    required this.biayaJarak,
    required this.hargaFinal,
    required this.biayaTambahan,
    this.alasanBiaya,
    this.biayaDiajukanAt,
    required this.persetujuanBiaya,
    required this.status,
    this.kedaluwarsaAt,
    this.mitraLat,
    this.mitraLng,
    this.mitraSnapshotAt,
    this.fotoSebelumUrl,
    this.fotoSesudahUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String kodeOrder;
  final String pelangganId;
  final String? mitraId;
  final String serviceId;
  final String alamat;
  final String kecamatan;
  final double lat;
  final double lng;
  final double jarakPusatKm;
  final double? jarakMitraKm;
  final String fotoLokasiUrl;
  final DateTime jadwal;
  final String? catatan;
  final double faktorSatuan;
  final int estimasiHarga;
  final int biayaJarak;
  final int hargaFinal;
  final int biayaTambahan;
  final String? alasanBiaya;
  final DateTime? biayaDiajukanAt;
  final FeeApproval persetujuanBiaya;
  final OrderStatus status;
  final DateTime? kedaluwarsaAt;
  final double? mitraLat;
  final double? mitraLng;
  final DateTime? mitraSnapshotAt;
  final String? fotoSebelumUrl;
  final String? fotoSesudahUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'] as String,
    kodeOrder: json['kode_order'] as String,
    pelangganId: json['pelanggan_id'] as String,
    mitraId: json['mitra_id'] as String?,
    serviceId: json['service_id'] as String,
    alamat: json['alamat'] as String,
    kecamatan: json['kecamatan'] as String,
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
    jarakPusatKm: (json['jarak_pusat_km'] as num).toDouble(),
    jarakMitraKm: (json['jarak_mitra_km'] as num?)?.toDouble(),
    fotoLokasiUrl: json['foto_lokasi_url'] as String,
    jadwal: DateTime.parse(json['jadwal'] as String).toUtc(),
    catatan: json['catatan'] as String?,
    faktorSatuan: (json['faktor_satuan'] as num).toDouble(),
    estimasiHarga: (json['estimasi_harga'] as num).toInt(),
    biayaJarak: (json['biaya_jarak'] as num).toInt(),
    hargaFinal: (json['harga_final'] as num).toInt(),
    biayaTambahan: (json['biaya_tambahan'] as num).toInt(),
    alasanBiaya: json['alasan_biaya'] as String?,
    biayaDiajukanAt: (json['biaya_diajukan_at'] as String?) == null
        ? null
        : DateTime.parse(json['biaya_diajukan_at'] as String).toUtc(),
    persetujuanBiaya: FeeApproval.fromJson(json['persetujuan_biaya']),
    status: OrderStatus.fromJson(json['status']),
    kedaluwarsaAt: (json['kedaluwarsa_at'] as String?) == null
        ? null
        : DateTime.parse(json['kedaluwarsa_at'] as String).toUtc(),
    mitraLat: (json['mitra_lat'] as num?)?.toDouble(),
    mitraLng: (json['mitra_lng'] as num?)?.toDouble(),
    mitraSnapshotAt: (json['mitra_snapshot_at'] as String?) == null
        ? null
        : DateTime.parse(json['mitra_snapshot_at'] as String).toUtc(),
    fotoSebelumUrl: json['foto_sebelum_url'] as String?,
    fotoSesudahUrl: json['foto_sesudah_url'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
    updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kode_order': kodeOrder,
    'pelanggan_id': pelangganId,
    'mitra_id': mitraId,
    'service_id': serviceId,
    'alamat': alamat,
    'kecamatan': kecamatan,
    'lat': lat,
    'lng': lng,
    'jarak_pusat_km': jarakPusatKm,
    'jarak_mitra_km': jarakMitraKm,
    'foto_lokasi_url': fotoLokasiUrl,
    'jadwal': jadwal.toUtc().toIso8601String(),
    'catatan': catatan,
    'faktor_satuan': faktorSatuan,
    'estimasi_harga': estimasiHarga,
    'biaya_jarak': biayaJarak,
    'harga_final': hargaFinal,
    'biaya_tambahan': biayaTambahan,
    'alasan_biaya': alasanBiaya,
    'biaya_diajukan_at': biayaDiajukanAt?.toUtc().toIso8601String(),
    'persetujuan_biaya': persetujuanBiaya.toJson(),
    'status': status.toJson(),
    'kedaluwarsa_at': kedaluwarsaAt?.toUtc().toIso8601String(),
    'mitra_lat': mitraLat,
    'mitra_lng': mitraLng,
    'mitra_snapshot_at': mitraSnapshotAt?.toUtc().toIso8601String(),
    'foto_sebelum_url': fotoSebelumUrl,
    'foto_sesudah_url': fotoSesudahUrl,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };
}

enum OrderStatus {
  menungguMitra,
  diambilMitra,
  menujuLokasi,
  dikerjakan,
  menungguPembayaran,
  selesai,
  dibatalkanPelanggan,
  kedaluwarsa,
  dispute;

  /// Unknown values throw [FormatException]; the calling Repository must
  /// catch it and expose an error state.
  static OrderStatus fromJson(Object? value) => switch (value) {
    'menunggu_mitra' => OrderStatus.menungguMitra,
    'diambil_mitra' => OrderStatus.diambilMitra,
    'menuju_lokasi' => OrderStatus.menujuLokasi,
    'dikerjakan' => OrderStatus.dikerjakan,
    'menunggu_pembayaran' => OrderStatus.menungguPembayaran,
    'selesai' => OrderStatus.selesai,
    'dibatalkan_pelanggan' => OrderStatus.dibatalkanPelanggan,
    'kedaluwarsa' => OrderStatus.kedaluwarsa,
    'dispute' => OrderStatus.dispute,
    _ => throw FormatException('Status order tidak dikenal: $value'),
  };

  String toJson() => switch (this) {
    OrderStatus.menungguMitra => 'menunggu_mitra',
    OrderStatus.diambilMitra => 'diambil_mitra',
    OrderStatus.menujuLokasi => 'menuju_lokasi',
    OrderStatus.dikerjakan => 'dikerjakan',
    OrderStatus.menungguPembayaran => 'menunggu_pembayaran',
    OrderStatus.selesai => 'selesai',
    OrderStatus.dibatalkanPelanggan => 'dibatalkan_pelanggan',
    OrderStatus.kedaluwarsa => 'kedaluwarsa',
    OrderStatus.dispute => 'dispute',
  };
}

enum FeeApproval {
  tidakAda,
  menunggu,
  disetujui,
  ditolak;

  /// Unknown values throw [FormatException]; the calling Repository must
  /// catch it and expose an error state.
  static FeeApproval fromJson(Object? value) => switch (value) {
    'tidak_ada' => FeeApproval.tidakAda,
    'menunggu' => FeeApproval.menunggu,
    'disetujui' => FeeApproval.disetujui,
    'ditolak' => FeeApproval.ditolak,
    _ => throw FormatException(
      'Status persetujuan biaya tidak dikenal: $value',
    ),
  };

  String toJson() => switch (this) {
    FeeApproval.tidakAda => 'tidak_ada',
    FeeApproval.menunggu => 'menunggu',
    FeeApproval.disetujui => 'disetujui',
    FeeApproval.ditolak => 'ditolak',
  };
}

class Service {
  const Service({
    required this.id,
    required this.nama,
    this.deskripsi,
    required this.tarifDasar,
    required this.satuan,
    required this.aktif,
    required this.createdAt,
  });

  final String id;
  final String nama;
  final String? deskripsi;
  final int tarifDasar;
  final ServiceUnit satuan;
  final bool aktif;
  final DateTime createdAt;

  factory Service.fromJson(Map<String, dynamic> json) => Service(
    id: json['id'] as String,
    nama: json['nama'] as String,
    deskripsi: json['deskripsi'] as String?,
    tarifDasar: (json['tarif_dasar'] as num).toInt(),
    satuan: ServiceUnit.fromJson(json['satuan']),
    aktif: json['aktif'] as bool,
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'deskripsi': deskripsi,
    'tarif_dasar': tarifDasar,
    'satuan': satuan.toJson(),
    'aktif': aktif,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

enum ServiceUnit {
  perOrder,
  perM2,
  perJam;

  /// Unknown values throw [FormatException]; the calling Repository must
  /// catch it and expose an error state.
  static ServiceUnit fromJson(Object? value) => switch (value) {
    'per_order' => ServiceUnit.perOrder,
    'per_m2' => ServiceUnit.perM2,
    'per_jam' => ServiceUnit.perJam,
    _ => throw FormatException('Satuan layanan tidak dikenal: $value'),
  };

  String toJson() => switch (this) {
    ServiceUnit.perOrder => 'per_order',
    ServiceUnit.perM2 => 'per_m2',
    ServiceUnit.perJam => 'per_jam',
  };
}

class Payment {
  const Payment({
    required this.id,
    required this.orderId,
    required this.metode,
    required this.nominal,
    this.buktiUrl,
    required this.status,
    this.alasanTolak,
    this.verifiedBy,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final PaymentMethod metode;
  final int nominal;
  final String? buktiUrl;
  final PaymentStatus status;
  final String? alasanTolak;
  final String? verifiedBy;
  final DateTime createdAt;

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
    id: json['id'] as String,
    orderId: json['order_id'] as String,
    metode: PaymentMethod.fromJson(json['metode']),
    nominal: (json['nominal'] as num).toInt(),
    buktiUrl: json['bukti_url'] as String?,
    status: PaymentStatus.fromJson(json['status']),
    alasanTolak: json['alasan_tolak'] as String?,
    verifiedBy: json['verified_by'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_id': orderId,
    'metode': metode.toJson(),
    'nominal': nominal,
    'bukti_url': buktiUrl,
    'status': status.toJson(),
    'alasan_tolak': alasanTolak,
    'verified_by': verifiedBy,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

enum PaymentMethod {
  cod,
  transfer;

  /// Unknown values throw [FormatException]; the calling Repository must
  /// catch it and expose an error state.
  static PaymentMethod fromJson(Object? value) => switch (value) {
    'cod' => PaymentMethod.cod,
    'transfer' => PaymentMethod.transfer,
    _ => throw FormatException('Metode pembayaran tidak dikenal: $value'),
  };

  String toJson() => switch (this) {
    PaymentMethod.cod => 'cod',
    PaymentMethod.transfer => 'transfer',
  };
}

enum PaymentStatus {
  menungguVerifikasi,
  lunas,
  ditolak;

  /// Unknown values throw [FormatException]; the calling Repository must
  /// catch it and expose an error state.
  static PaymentStatus fromJson(Object? value) => switch (value) {
    'menunggu_verifikasi' => PaymentStatus.menungguVerifikasi,
    'lunas' => PaymentStatus.lunas,
    'ditolak' => PaymentStatus.ditolak,
    _ => throw FormatException('Status pembayaran tidak dikenal: $value'),
  };

  String toJson() => switch (this) {
    PaymentStatus.menungguVerifikasi => 'menunggu_verifikasi',
    PaymentStatus.lunas => 'lunas',
    PaymentStatus.ditolak => 'ditolak',
  };
}

class Rating {
  const Rating({
    required this.id,
    required this.orderId,
    required this.pelangganId,
    required this.mitraId,
    required this.bintang,
    this.ulasan,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String pelangganId;
  final String mitraId;
  final int bintang;
  final String? ulasan;
  final DateTime createdAt;

  factory Rating.fromJson(Map<String, dynamic> json) => Rating(
    id: json['id'] as String,
    orderId: json['order_id'] as String,
    pelangganId: json['pelanggan_id'] as String,
    mitraId: json['mitra_id'] as String,
    bintang: (json['bintang'] as num).toInt(),
    ulasan: json['ulasan'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_id': orderId,
    'pelanggan_id': pelangganId,
    'mitra_id': mitraId,
    'bintang': bintang,
    'ulasan': ulasan,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

class MitraCancelLog {
  const MitraCancelLog({
    required this.id,
    required this.orderId,
    required this.mitraId,
    required this.alasan,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String mitraId;
  final String alasan;
  final DateTime createdAt;

  factory MitraCancelLog.fromJson(Map<String, dynamic> json) => MitraCancelLog(
    id: json['id'] as String,
    orderId: json['order_id'] as String,
    mitraId: json['mitra_id'] as String,
    alasan: json['alasan'] as String,
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_id': orderId,
    'mitra_id': mitraId,
    'alasan': alasan,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

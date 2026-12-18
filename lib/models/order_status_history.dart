import 'order.dart';

class OrderStatusHistory {
  const OrderStatusHistory({
    required this.id,
    required this.orderId,
    required this.status,
    this.oleh,
    this.catatan,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final OrderStatus status;
  final String? oleh;
  final String? catatan;
  final DateTime createdAt;

  factory OrderStatusHistory.fromJson(Map<String, dynamic> json) =>
      OrderStatusHistory(
        id: json['id'] as String,
        orderId: json['order_id'] as String,
        status: OrderStatus.fromJson(json['status']),
        oleh: json['oleh'] as String?,
        catatan: json['catatan'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_id': orderId,
    'status': status.toJson(),
    'oleh': oleh,
    'catatan': catatan,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

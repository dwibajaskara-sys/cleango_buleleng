import '../../../models/complaint.dart';
import '../../../models/mitra_public.dart';
import '../../../models/order.dart';
import '../../../models/order_status_history.dart';
import '../../../models/rating.dart';

class CustomerOrderTimelineData {
  const CustomerOrderTimelineData({
    required this.order,
    required this.history,
    required this.complaints,
    required this.komplainMaksHari,
    this.mitra,
    this.rating,
  });

  final Order order;
  final List<OrderStatusHistory> history;
  final List<Complaint> complaints;
  final int komplainMaksHari;
  final MitraPublic? mitra;
  final Rating? rating;

  bool get canCancel => order.status == OrderStatus.menungguMitra;

  bool get canDecideAdditionalFee =>
      order.persetujuanBiaya == FeeApproval.menunggu;

  bool get canRate =>
      order.status == OrderStatus.selesai &&
      order.mitraId != null &&
      rating == null;

  bool get canSubmitComplaint {
    if (switch (order.status) {
      OrderStatus.diambilMitra ||
      OrderStatus.menujuLokasi ||
      OrderStatus.dikerjakan ||
      OrderStatus.menungguPembayaran => true,
      _ => false,
    }) {
      return true;
    }

    if (order.status != OrderStatus.selesai || komplainMaksHari < 0) {
      return false;
    }

    final completedAt = _completedAt;
    if (completedAt == null) {
      return false;
    }

    final deadline = completedAt.add(Duration(days: komplainMaksHari));
    return !DateTime.now().toUtc().isAfter(deadline);
  }

  DateTime? get _completedAt {
    for (final item in history.reversed) {
      if (item.status == OrderStatus.selesai) {
        return item.createdAt;
      }
    }
    return null;
  }
}

abstract interface class CustomerOrderTimelineDataSource {
  Future<CustomerOrderTimelineData> loadTimeline(String orderId);

  Future<void> cancelOrder(String orderId);

  Future<void> decideAdditionalFee(String orderId, {required bool approve});

  Future<void> submitComplaint(String orderId, String content);
}

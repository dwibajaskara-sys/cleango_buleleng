import '../../../models/mitra_public.dart';
import '../../../models/order.dart';
import '../../../models/rating.dart';

class CustomerRatingData {
  const CustomerRatingData({required this.order, this.rating, this.mitra});

  final Order order;
  final Rating? rating;
  final MitraPublic? mitra;

  bool get canSubmitRating =>
      order.status == OrderStatus.selesai &&
      order.mitraId != null &&
      rating == null;
}

abstract interface class CustomerRatingDataSource {
  Future<CustomerRatingData> loadRating(String orderId);

  Future<Rating> submitRating(
    String orderId, {
    required int stars,
    String? comment,
  });
}

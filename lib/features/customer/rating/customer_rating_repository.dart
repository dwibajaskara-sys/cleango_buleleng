import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/mitra_public.dart';
import '../../../models/order.dart';
import '../../../models/rating.dart';
import 'customer_rating_data.dart';

class CustomerRatingRepository implements CustomerRatingDataSource {
  CustomerRatingRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<CustomerRatingData> loadRating(String orderId) async {
    _requireSignedInUser();
    final orderRow = await _client
        .from('orders')
        .select()
        .eq('id', orderId)
        .maybeSingle();
    if (orderRow == null) {
      throw StateError('Pesanan tidak ditemukan atau tidak dapat diakses.');
    }

    final order = Order.fromJson(orderRow);
    final responses = await Future.wait<dynamic>([
      _client.from('ratings').select().eq('order_id', orderId).maybeSingle(),
      order.mitraId == null
          ? Future<Map<String, dynamic>?>.value(null)
          : _client
                .from('mitra_public')
                .select()
                .eq('id', order.mitraId!)
                .maybeSingle(),
    ]);
    final ratingRow = responses[0] as Map<String, dynamic>?;
    final mitraRow = responses[1] as Map<String, dynamic>?;

    return CustomerRatingData(
      order: order,
      rating: ratingRow == null ? null : Rating.fromJson(ratingRow),
      mitra: mitraRow == null ? null : MitraPublic.fromJson(mitraRow),
    );
  }

  @override
  Future<Rating> submitRating(
    String orderId, {
    required int stars,
    String? comment,
  }) async {
    if (stars < 1 || stars > 5) {
      throw RangeError.range(stars, 1, 5, 'stars');
    }
    final user = _requireSignedInUser();
    final ratingData = await loadRating(orderId);
    if (!ratingData.canSubmitRating) {
      throw StateError(
        'Rating hanya dapat dikirim satu kali setelah pesanan selesai.',
      );
    }

    final trimmedComment = comment?.trim();
    final result = await _client
        .from('ratings')
        .insert({
          'order_id': ratingData.order.id,
          'pelanggan_id': user.id,
          'mitra_id': ratingData.order.mitraId,
          'bintang': stars,
          'ulasan': trimmedComment == null || trimmedComment.isEmpty
              ? null
              : trimmedComment,
        })
        .select()
        .single();
    return Rating.fromJson(result);
  }

  User _requireSignedInUser() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError(
        'Sesi pelanggan tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return user;
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/complaint.dart';
import '../../../models/mitra_public.dart';
import '../../../models/order.dart';
import '../../../models/order_status_history.dart';
import '../../../models/rating.dart';
import 'customer_order_timeline_data.dart';

class CustomerOrderTimelineRepository
    implements CustomerOrderTimelineDataSource {
  CustomerOrderTimelineRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<CustomerOrderTimelineData> loadTimeline(String orderId) async {
    _requireSignedInUser();
    await _client.rpc('expire_stale_orders');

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
      _client
          .from('order_status_history')
          .select()
          .eq('order_id', orderId)
          .order('created_at'),
      _client
          .from('complaints')
          .select()
          .eq('order_id', orderId)
          .order('created_at', ascending: false),
      order.mitraId == null
          ? Future<Map<String, dynamic>?>.value(null)
          : _client
                .from('mitra_public')
                .select()
                .eq('id', order.mitraId!)
                .maybeSingle(),
      _client.from('ratings').select().eq('order_id', orderId).maybeSingle(),
      _client
          .from('app_settings')
          .select('value')
          .eq('key', 'komplain_maks_hari')
          .maybeSingle(),
    ]);

    final history = (responses[0] as List<dynamic>)
        .map(
          (row) => OrderStatusHistory.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(growable: false);
    final complaints = (responses[1] as List<dynamic>)
        .map((row) => Complaint.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
    final mitraRow = responses[2] as Map<String, dynamic>?;
    final ratingRow = responses[3] as Map<String, dynamic>?;
    final settingRow = responses[4] as Map<String, dynamic>?;

    return CustomerOrderTimelineData(
      order: order,
      history: history,
      complaints: complaints,
      mitra: mitraRow == null ? null : MitraPublic.fromJson(mitraRow),
      rating: ratingRow == null ? null : Rating.fromJson(ratingRow),
      komplainMaksHari: _readComplaintWindow(settingRow),
    );
  }

  @override
  Future<void> cancelOrder(String orderId) async {
    _requireSignedInUser();
    await _client.rpc(
      'batalkan_order_pelanggan',
      params: {'p_order_id': orderId},
    );
  }

  @override
  Future<void> decideAdditionalFee(
    String orderId, {
    required bool approve,
  }) async {
    _requireSignedInUser();
    await _client.rpc(
      'putuskan_biaya_tambahan',
      params: {'p_order_id': orderId, 'p_setuju': approve},
    );
  }

  @override
  Future<void> submitComplaint(String orderId, String content) async {
    _requireSignedInUser();
    await _client.rpc(
      'ajukan_komplain',
      params: {'p_order_id': orderId, 'p_isi': content.trim()},
    );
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

  int _readComplaintWindow(Map<String, dynamic>? settingRow) {
    final rawValue = settingRow?['value'];
    final value = rawValue is String ? int.tryParse(rawValue) : null;
    if (value == null || value < 0) {
      throw FormatException(
        'Pengaturan komplain_maks_hari tidak valid: $rawValue.',
      );
    }
    return value;
  }
}

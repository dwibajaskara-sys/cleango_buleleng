import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/order.dart';

/// Error yang dilempar Repository agar Provider bisa menampilkan pesan
/// berbahasa Indonesia di ErrorState / SnackBar.
class MitraAdditionalCostException implements Exception {
  const MitraAdditionalCostException(this.message);

  final String message;

  @override
  String toString() => 'MitraAdditionalCostException: $message';
}

/// Repository Ajukan Biaya Tambahan (Screen 17).
///
/// Tanggung jawab:
/// - baca app_settings.batas_biaya_tambahan_persen (jangan hardcode 50 —
///   DATABASE.md §3.2)
/// - baca order segar (cek status dikerjakan + persetujuan_biaya)
/// - rpc('ajukan_biaya_tambahan', {p_order_id, p_nominal, p_alasan})
///
/// TIDAK melakukan validasi bisnis lengkap (itu Provider + RPC sebagai
/// lapis kedua). TIDAK mengubah status order selain lewat RPC.
class MitraAdditionalCostRepository {
  MitraAdditionalCostRepository(this._client);

  final SupabaseClient _client;

  String _requireUid() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw const MitraAdditionalCostException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  /// Baca batas biaya tambahan (%) dari app_settings. Nilai teks -> int.
  Future<int> fetchBatasPersen() async {
    _requireUid();
    try {
      final row = await _client
          .from('app_settings')
          .select('value')
          .eq('key', 'batas_biaya_tambahan_persen')
          .single();
      final value = (Map<String, dynamic>.from(row))['value'] as String?;
      final parsed = int.tryParse((value ?? '').trim());
      if (parsed == null) {
        throw const MitraAdditionalCostException(
          'Pengaturan batas biaya tambahan tidak valid.',
        );
      }
      return parsed;
    } on PostgrestException catch (e) {
      throw MitraAdditionalCostException(
        e.message.isEmpty
            ? 'Gagal memuat pengaturan batas biaya tambahan.'
            : e.message,
      );
    } catch (e) {
      if (e is MitraAdditionalCostException) rethrow;
      throw const MitraAdditionalCostException(
        'Gagal memuat pengaturan batas biaya tambahan. Periksa koneksi Anda.',
      );
    }
  }

  /// Ambil order segar (RLS: hanya milik mitra pemanggil).
  Future<Order> fetchOrderById(String orderId) async {
    _requireUid();
    try {
      final row = await _client
          .from('orders')
          .select()
          .eq('id', orderId)
          .single();
      return Order.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw MitraAdditionalCostException(
        e.message.isEmpty ? 'Gagal memuat order.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraAdditionalCostException('Data order tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraAdditionalCostException(
        'Gagal memuat order. Periksa koneksi Anda.',
      );
    }
  }

  /// Ajukan biaya tambahan lewat RPC ajukan_biaya_tambahan.
  /// Mengembalikan order terbaru (persetujuan_biaya = menunggu).
  Future<Order> ajukanBiayaTambahan({
    required String orderId,
    required int nominal,
    required String alasan,
  }) async {
    _requireUid();
    try {
      final row = await _client.rpc(
        'ajukan_biaya_tambahan',
        params: {
          'p_order_id': orderId,
          'p_nominal': nominal,
          'p_alasan': alasan.trim(),
        },
      );
      return Order.fromJson(Map<String, dynamic>.from(row as Map));
    } on PostgrestException catch (e) {
      // Pesan RPC sudah berbahasa Indonesia (mis. "Biaya tambahan hanya bisa
      // diajukan saat status dikerjakan", "Biaya tambahan sudah pernah
      // diajukan untuk order ini", "Biaya tambahan maksimal Rp... (50% dari
      // estimasi)"). Diteruskan apa adanya.
      throw MitraAdditionalCostException(
        e.message.isEmpty ? 'Gagal mengajukan biaya tambahan.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraAdditionalCostException('Data order tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraAdditionalCostException(
        'Gagal mengajukan biaya tambahan. Periksa koneksi Anda.',
      );
    }
  }
}
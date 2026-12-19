import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/order.dart';
import '../../../models/rating.dart';

/// Error yang dilempar Repository agar Provider bisa menampilkan pesan
/// berbahasa Indonesia di ErrorState / SnackBar.
class MitraEarningsException implements Exception {
  const MitraEarningsException(this.message);

  final String message;

  @override
  String toString() => 'MitraEarningsException: $message';
}

/// Repository Pendapatan, Rating & Riwayat Mitra (Screen 18).
///
/// Tanggung jawab:
/// - baca order selesai milik mitra (RLS orders_select: mitra_id = auth.uid)
/// - baca rating milik mitra (RLS ratings_select: mitra_id = auth.uid)
/// - baca nama layanan untuk riwayat (services.inFilter, RLS services_select)
///
/// Tidak ada RPC (baca via RLS). Tidak memanggil Supabase dari Screen.
class MitraEarningsRepository {
  MitraEarningsRepository(this._client);

  final SupabaseClient _client;

  String _requireUid() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw const MitraEarningsException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  /// Order selesai milik mitra (terbaru dulu).
  Future<List<Order>> fetchCompletedOrders() async {
    final uid = _requireUid();
    try {
      final rows = await _client
          .from('orders')
          .select()
          .eq('mitra_id', uid)
          .eq('status', 'selesai')
          .order('created_at', ascending: false);
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      return list.map(Order.fromJson).toList(growable: false);
    } on PostgrestException catch (e) {
      throw MitraEarningsException(
        e.message.isEmpty ? 'Gagal memuat order selesai.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraEarningsException('Data order tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraEarningsException(
        'Gagal memuat order selesai. Periksa koneksi Anda.',
      );
    }
  }

  /// Rating yang diterima mitra (terbaru dulu).
  Future<List<Rating>> fetchRatings() async {
    final uid = _requireUid();
    try {
      final rows = await _client
          .from('ratings')
          .select()
          .eq('mitra_id', uid)
          .order('created_at', ascending: false);
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      return list.map(Rating.fromJson).toList(growable: false);
    } on PostgrestException catch (e) {
      throw MitraEarningsException(
        e.message.isEmpty ? 'Gagal memuat rating.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraEarningsException('Data rating tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraEarningsException(
        'Gagal memuat rating. Periksa koneksi Anda.',
      );
    }
  }

  /// Nama layanan untuk sekumpulan service_id (riwayat). Map id -> nama.
  Future<Map<String, String>> fetchServiceNames(Set<String> serviceIds) async {
    _requireUid();
    if (serviceIds.isEmpty) return const {};
    try {
      final rows = await _client
          .from('services')
          .select('id, nama')
          .inFilter('id', serviceIds.toList());
      final result = <String, String>{};
      for (final row in (rows as List)) {
        final map = Map<String, dynamic>.from(row as Map);
        final id = map['id'] as String?;
        final nama = map['nama'] as String?;
        if (id != null && nama != null) {
          result[id] = nama;
        }
      }
      return result;
    } on PostgrestException catch (e) {
      throw MitraEarningsException(
        e.message.isEmpty ? 'Gagal memuat nama layanan.' : e.message,
      );
    } catch (_) {
      throw const MitraEarningsException(
        'Gagal memuat nama layanan. Periksa koneksi Anda.',
      );
    }
  }
}
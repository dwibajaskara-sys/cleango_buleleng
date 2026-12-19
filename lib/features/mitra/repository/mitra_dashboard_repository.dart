import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/mitra_document.dart';
import '../../../models/order_public.dart';
import '../../../models/profile.dart';

/// Error yang dilempar Repository agar Provider bisa menampilkan pesan
/// berbahasa Indonesia di ErrorState / SnackBar.
class MitraDashboardException implements Exception {
  const MitraDashboardException(this.message);

  final String message;

  @override
  String toString() => 'MitraDashboardException: $message';
}

/// Repository Dashboard Mitra (Screen 14).
///
/// Satu-satunya lapisan yang berbicara dengan Supabase untuk T21.
/// Semua query mengikuti DATABASE.md §10 "Dashboard Mitra (14)":
///   - rpc('expire_stale_orders')
///   - from('orders_public').select()
///   - from('profiles').select().eq('id', uid).single()
///   - from('mitra_documents').select().eq('mitra_id', uid)
///     .order('created_at', ascending: false).limit(1)
///   - from('services').select('id, nama').inFilter(...)
///
/// Tidak ada INSERT/UPDATE langsung ke orders (aturan emas DATABASE.md §1).
/// Update yang diizinkan hanya profiles.is_online (RLS profiles_update_own,
/// kolom is_online tidak di-guard trigger guard_profiles_update).
class MitraDashboardRepository {
  MitraDashboardRepository(this._client);

  final SupabaseClient _client;

  String _requireUid() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw const MitraDashboardException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  /// Panggil RPC expire_stale_orders. Tidak melempar bila gagal? Ya, lempar
  /// agar Provider bisa memutuskan (biasanya tetap lanjut ambil data).
  Future<void> expireStaleOrders() async {
    try {
      await _client.rpc('expire_stale_orders');
    } on PostgrestException catch (e) {
      throw MitraDashboardException(
        e.message.isEmpty ? 'Gagal memperbarui status order.' : e.message,
      );
    } catch (_) {
      throw const MitraDashboardException(
        'Gagal memperbarui status order. Periksa koneksi Anda.',
      );
    }
  }

  /// Profil mitra yang sedang login.
  Future<Profile> fetchOwnProfile() async {
    final uid = _requireUid();
    try {
      final row = await _client
          .from('profiles')
          .select()
          .eq('id', uid)
          .single();
      return Profile.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw MitraDashboardException(
        e.message.isEmpty ? 'Gagal memuat profil mitra.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraDashboardException(
        'Data profil mitra tidak valid: ${e.message}',
      );
    } catch (_) {
      throw const MitraDashboardException(
        'Gagal memuat profil mitra. Periksa koneksi Anda.',
      );
    }
  }

  /// Dokumen verifikasi terbaru milik mitra (nullable: belum pernah upload).
  Future<MitraDocument?> fetchLatestDocument() async {
    final uid = _requireUid();
    try {
      final rows = await _client
          .from('mitra_documents')
          .select()
          .eq('mitra_id', uid)
          .order('created_at', ascending: false)
          .limit(1);
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      if (list.isEmpty) return null;
      return MitraDocument.fromJson(list.first);
    } on PostgrestException catch (e) {
      throw MitraDashboardException(
        e.message.isEmpty ? 'Gagal memuat dokumen verifikasi.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraDashboardException(
        'Data dokumen verifikasi tidak valid: ${e.message}',
      );
    } catch (_) {
      throw const MitraDashboardException(
        'Gagal memuat dokumen verifikasi. Periksa koneksi Anda.',
      );
    }
  }

  /// Daftar order masuk dari view orders_public.
  /// View kosong bila pemanggil bukan mitra verified+online+tidak suspended.
  Future<List<OrderPublic>> fetchOrdersPublic() async {
    try {
      final rows = await _client.from('orders_public').select();
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      return list.map(OrderPublic.fromJson).toList(growable: false);
    } on PostgrestException catch (e) {
      throw MitraDashboardException(
        e.message.isEmpty ? 'Gagal memuat daftar order masuk.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraDashboardException(
        'Data order masuk tidak valid: ${e.message}',
      );
    } catch (_) {
      throw const MitraDashboardException(
        'Gagal memuat daftar order masuk. Periksa koneksi Anda.',
      );
    }
  }

  /// Nama layanan untuk sekumpulan service_id (orders_public tidak punya
  /// relasi ke services — DATABASE.md §4). Mengembalikan map id -> nama.
  Future<Map<String, String>> fetchServiceNames(Set<String> serviceIds) async {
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
      throw MitraDashboardException(
        e.message.isEmpty ? 'Gagal memuat nama layanan.' : e.message,
      );
    } catch (_) {
      throw const MitraDashboardException(
        'Gagal memuat nama layanan. Periksa koneksi Anda.',
      );
    }
  }

  /// Toggle online/offline. Hanya kolom is_online yang diubah.
  /// Mengembalikan Profile terbaru setelah update.
  Future<Profile> updateOnlineStatus({required bool isOnline}) async {
    final uid = _requireUid();
    try {
      final row = await _client
          .from('profiles')
          .update({'is_online': isOnline})
          .eq('id', uid)
          .select()
          .single();
      return Profile.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw MitraDashboardException(
        e.message.isEmpty
            ? 'Gagal mengubah status online. Coba lagi.'
            : e.message,
      );
    } on FormatException catch (e) {
      throw MitraDashboardException(
        'Data profil mitra tidak valid: ${e.message}',
      );
    } catch (_) {
      throw const MitraDashboardException(
        'Gagal mengubah status online. Periksa koneksi Anda.',
      );
    }
  }
}
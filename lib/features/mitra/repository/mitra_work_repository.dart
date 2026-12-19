import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/order.dart';

/// Error yang dilempar Repository agar Provider bisa menampilkan pesan
/// berbahasa Indonesia di ErrorState / SnackBar.
class MitraWorkException implements Exception {
  const MitraWorkException(this.message);

  final String message;

  @override
  String toString() => 'MitraWorkException: $message';
}

/// Repository Halaman Kerja Mitra (Screen 16).
///
/// Tanggung jawab:
/// - rpc('server_time') -> waktu server UTC untuk watermark
/// - upload foto ke bucket `order-photos` path `<uid>/<order_id>/sebelum.jpg`
///   atau `sesudah.jpg` (upsert: true untuk ambil ulang)
/// - rpc('simpan_foto_kerja', {p_order_id, p_jenis, p_path})
/// - baca order segar + signed URL foto
///
/// TIDAK melakukan watermark (itu fungsi murni ImageWatermark di Provider)
/// dan TIDAK mengubah status order ke menunggu_pembayaran (itu Screen 15).
class MitraWorkRepository {
  MitraWorkRepository(this._client);

  final SupabaseClient _client;

  static const String _bucket = 'order-photos';

  String _requireUid() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw const MitraWorkException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  // ---------------------------------------------------------------------
  // Waktu server
  // ---------------------------------------------------------------------

  /// Waktu server UTC dari RPC server_time. Dipakai untuk watermark
  /// (bukan jam perangkat — ARCHITECTURE §9).
  Future<DateTime> fetchServerTimeUtc() async {
    _requireUid();
    try {
      final result = await _client.rpc('server_time');
      if (result is String) {
        return DateTime.parse(result).toUtc();
      }
      // Postgrest kadang mengembalikan String; bila tipe lain, coba toString.
      if (result != null) {
        return DateTime.parse(result.toString()).toUtc();
      }
      throw const MitraWorkException('Waktu server tidak tersedia.');
    } on PostgrestException catch (e) {
      throw MitraWorkException(
        e.message.isEmpty ? 'Gagal mendapatkan waktu server.' : e.message,
      );
    } on FormatException {
      throw const MitraWorkException('Format waktu server tidak valid.');
    } catch (_) {
      throw const MitraWorkException(
        'Gagal mendapatkan waktu server. Periksa koneksi Anda.',
      );
    }
  }

  // ---------------------------------------------------------------------
  // Order
  // ---------------------------------------------------------------------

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
      throw MitraWorkException(
        e.message.isEmpty ? 'Gagal memuat order.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraWorkException('Data order tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraWorkException(
        'Gagal memuat order. Periksa koneksi Anda.',
      );
    }
  }

  /// Signed URL untuk path di bucket order-photos (private). Null bila path
  /// null/kosong.
  Future<String?> createOrderPhotoSignedUrl(String? path) async {
    if (path == null || path.trim().isEmpty) return null;
    try {
      return await _client.storage.from(_bucket).createSignedUrl(path, 60 * 5);
    } on StorageException catch (e) {
      throw MitraWorkException(
        e.message.isEmpty ? 'Gagal memuat foto order.' : e.message,
      );
    } catch (_) {
      throw const MitraWorkException(
        'Gagal memuat foto order. Periksa koneksi Anda.',
      );
    }
  }

  // ---------------------------------------------------------------------
  // Upload + simpan foto
  // ---------------------------------------------------------------------

  /// Path storage untuk foto kerja: `<uid>/<order_id>/<jenis>.jpg`
  String buildPhotoPath({required String orderId, required String jenis}) {
    final uid = _requireUid();
    return '$uid/$orderId/$jenis.jpg';
  }

  /// Upload bytes JPEG ke bucket order-photos (upsert: true).
  /// Mengembalikan path yang diunggah.
  Future<String> uploadWorkPhoto({
    required String orderId,
    required String jenis,
    required Uint8List jpegBytes,
  }) async {
    final path = buildPhotoPath(orderId: orderId, jenis: jenis);
    try {
      await _client.storage.from(_bucket).uploadBinary(
            path,
            jpegBytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );
      return path;
    } on StorageException catch (e) {
      throw MitraWorkException(
        e.message.isEmpty ? 'Gagal mengunggah foto.' : e.message,
      );
    } catch (_) {
      throw const MitraWorkException(
        'Gagal mengunggah foto. Periksa koneksi Anda.',
      );
    }
  }

  /// Simpan path foto ke order lewat RPC simpan_foto_kerja.
  /// [jenis] = 'sebelum' / 'sesudah'. Mengembalikan order terbaru.
  Future<Order> simpanFotoKerja({
    required String orderId,
    required String jenis,
    required String path,
  }) async {
    _requireUid();
    try {
      final row = await _client.rpc(
        'simpan_foto_kerja',
        params: {
          'p_order_id': orderId,
          'p_jenis': jenis,
          'p_path': path,
        },
      );
      return Order.fromJson(Map<String, dynamic>.from(row as Map));
    } on PostgrestException catch (e) {
      throw MitraWorkException(
        e.message.isEmpty ? 'Gagal menyimpan foto kerja.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraWorkException('Data order tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraWorkException(
        'Gagal menyimpan foto kerja. Periksa koneksi Anda.',
      );
    }
  }
}
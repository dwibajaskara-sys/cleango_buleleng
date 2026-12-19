import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/order.dart';
import '../../../models/order_addon.dart';
import '../../../models/order_status_history.dart';
import '../../../models/payment.dart';

/// Error yang dilempar Repository agar Provider bisa menampilkan pesan
/// berbahasa Indonesia di ErrorState / SnackBar.
class MitraOrderException implements Exception {
  const MitraOrderException(this.message);

  final String message;

  @override
  String toString() => 'MitraOrderException: $message';
}

/// Kontak pelanggan untuk order aktif milik mitra (view pelanggan_kontak).
/// Sengaja memakai record Dart, bukan model baru di lib/models/ (models milik
/// Ketua; aturan TASKS.md §5).
typedef PelangganKontak = ({String nama, String? noHp});

/// Repository Detail Order Mitra (Screen 15).
///
/// Satu-satunya lapisan yang berbicara dengan Supabase untuk T22.
/// Query mengikuti DATABASE.md §10 "Detail Order Mitra (15)" dan kontrak RPC
/// ARCHITECTURE §5.14:
///   - from('orders').select().eq('id', id)
///   - from('pelanggan_kontak').select().eq('order_id', id)
///   - from('order_addons').select().eq('order_id', id)
///   - from('order_status_history').select().eq('order_id', id)
///   - from('payments').select().eq('order_id', id)
///   - rpc('ambil_order', {p_order_id, p_lat, p_lng}) -> List (kosong = sudah diambil)
///   - rpc('ubah_status_order', {p_order_id, p_status_baru, ...})
///   - rpc('batalkan_order_mitra', {p_order_id, p_alasan})
///   - rpc('expire_stale_orders')
///
/// Konfirmasi pembayaran SENGAJA tidak ada di sini (TASKS.md §5: Rona memakai
/// provider/repository pembayaran milik Syaeful; belum tersedia).
class MitraOrderRepository {
  MitraOrderRepository(this._client);

  final SupabaseClient _client;

  String _requireUid() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw const MitraOrderException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  // ---------------------------------------------------------------------
  // Baca data
  // ---------------------------------------------------------------------

  /// Ambil order segar dari tabel orders (hanya bisa dibaca mitra pemilik
  /// order — RLS orders_select). Dipakai mode B (setelah diambil).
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
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal memuat detail order.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraOrderException('Data order tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraOrderException(
        'Gagal memuat detail order. Periksa koneksi Anda.',
      );
    }
  }

  /// Kontak pelanggan untuk order aktif milik mitra (view pelanggan_kontak).
  /// Mengembalikan null bila tidak ada (mis. order belum diambil / sudah selesai).
  Future<PelangganKontak?> fetchPelangganKontak(String orderId) async {
    _requireUid();
    try {
      final rows = await _client
          .from('pelanggan_kontak')
          .select()
          .eq('order_id', orderId)
          .limit(1);
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      if (list.isEmpty) return null;
      final row = list.first;
      final nama = row['nama'] as String?;
      if (nama == null) return null;
      return (nama: nama, noHp: row['no_hp'] as String?);
    } on PostgrestException catch (e) {
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal memuat kontak pelanggan.' : e.message,
      );
    } catch (_) {
      throw const MitraOrderException(
        'Gagal memuat kontak pelanggan. Periksa koneksi Anda.',
      );
    }
  }

  /// Add-on yang dipilih pada order (untuk rincian harga).
  Future<List<OrderAddon>> fetchOrderAddons(String orderId) async {
    _requireUid();
    try {
      final rows = await _client
          .from('order_addons')
          .select()
          .eq('order_id', orderId);
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      return list.map(OrderAddon.fromJson).toList(growable: false);
    } on PostgrestException catch (e) {
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal memuat add-on order.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraOrderException('Data add-on tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraOrderException(
        'Gagal memuat add-on order. Periksa koneksi Anda.',
      );
    }
  }

  /// Riwayat status order (terbaru dulu).
  Future<List<OrderStatusHistory>> fetchStatusHistory(String orderId) async {
    _requireUid();
    try {
      final rows = await _client
          .from('order_status_history')
          .select()
          .eq('order_id', orderId)
          .order('created_at', ascending: false);
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      return list.map(OrderStatusHistory.fromJson).toList(growable: false);
    } on PostgrestException catch (e) {
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal memuat riwayat status.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraOrderException('Data riwayat tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraOrderException(
        'Gagal memuat riwayat status. Periksa koneksi Anda.',
      );
    }
  }

  /// Pembayaran terbaru untuk order (baca saja; konfirmasi ditunda ke
  /// modul Syaeful).
  Future<Payment?> fetchLatestPayment(String orderId) async {
    _requireUid();
    try {
      final rows = await _client
          .from('payments')
          .select()
          .eq('order_id', orderId)
          .order('created_at', ascending: false)
          .limit(1);
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      if (list.isEmpty) return null;
      return Payment.fromJson(list.first);
    } on PostgrestException catch (e) {
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal memuat data pembayaran.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraOrderException('Data pembayaran tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraOrderException(
        'Gagal memuat data pembayaran. Periksa koneksi Anda.',
      );
    }
  }

  /// Nama layanan untuk satu service_id. Null bila tidak ditemukan.
  Future<String?> fetchServiceName(String serviceId) async {
    _requireUid();
    try {
      final row = await _client
          .from('services')
          .select('nama')
          .eq('id', serviceId)
          .maybeSingle();
      if (row == null) return null;
      return (Map<String, dynamic>.from(row))['nama'] as String?;
    } on PostgrestException catch (e) {
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal memuat nama layanan.' : e.message,
      );
    } catch (_) {
      throw const MitraOrderException(
        'Gagal memuat nama layanan. Periksa koneksi Anda.',
      );
    }
  }

  /// Signed URL untuk path objek di bucket order-photos (private).
  /// Mengembalikan null bila path null/kosong.
  Future<String?> createOrderPhotoSignedUrl(String? path) async {
    if (path == null || path.trim().isEmpty) return null;
    try {
      final signed = await _client.storage
          .from('order-photos')
          .createSignedUrl(path, 60 * 5);
      return signed;
    } on StorageException catch (e) {
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal memuat foto order.' : e.message,
      );
    } catch (_) {
      throw const MitraOrderException(
        'Gagal memuat foto order. Periksa koneksi Anda.',
      );
    }
  }

  /// Panggil RPC expire_stale_orders (sama seperti T21).
  Future<void> expireStaleOrders() async {
    _requireUid();
    try {
      await _client.rpc('expire_stale_orders');
    } on PostgrestException catch (e) {
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal memperbarui status order.' : e.message,
      );
    } catch (_) {
      throw const MitraOrderException(
        'Gagal memperbarui status order. Periksa koneksi Anda.',
      );
    }
  }

  // ---------------------------------------------------------------------
  // Aksi (RPC)
  // ---------------------------------------------------------------------

  /// Ambil order secara atomik (anti double-order).
  ///
  /// RPC `ambil_order(p_order_id, p_lat, p_lng)` mengembalikan `setof orders`
  /// -> di Dart berupa List. List kosong berarti order sudah diambil mitra
  /// lain / kedaluwarsa / tidak tersedia.
  ///
  /// Mengembalikan Order bila sukses, atau null bila hasil kosong.
  Future<Order?> ambilOrder({
    required String orderId,
    required double lat,
    required double lng,
  }) async {
    _requireUid();
    try {
      final result = await _client.rpc(
        'ambil_order',
        params: {
          'p_order_id': orderId,
          'p_lat': lat,
          'p_lng': lng,
        },
      );
      final list = List<Map<String, dynamic>>.from(
        (result as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      if (list.isEmpty) return null;
      return Order.fromJson(list.first);
    } on PostgrestException catch (e) {
      // Pesan RPC sudah berbahasa Indonesia (mis. "Akun Anda belum
      // terverifikasi", "Aktifkan status Online terlebih dahulu",
      // "Lokasi (GPS) Anda diperlukan...").
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal mengambil order.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraOrderException('Data order tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraOrderException(
        'Gagal mengambil order. Periksa koneksi Anda.',
      );
    }
  }

  /// Ubah status order milik mitra lewat RPC ubah_status_order.
  /// [statusBaru] salah satu: 'menuju_lokasi', 'dikerjakan',
  /// 'menunggu_pembayaran'. [lat]/[lng] hanya dipakai saat menuju_lokasi.
  Future<Order> ubahStatusOrder({
    required String orderId,
    required String statusBaru,
    double? lat,
    double? lng,
    String? catatan,
  }) async {
    _requireUid();
    try {
      final params = <String, dynamic>{
        'p_order_id': orderId,
        'p_status_baru': statusBaru,
      };
      if (lat != null) params['p_lat'] = lat;
      if (lng != null) params['p_lng'] = lng;
      if (catatan != null && catatan.trim().isNotEmpty) {
        params['p_catatan'] = catatan.trim();
      }
      final row = await _client.rpc('ubah_status_order', params: params);
      return Order.fromJson(Map<String, dynamic>.from(row as Map));
    } on PostgrestException catch (e) {
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal mengubah status order.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraOrderException('Data order tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraOrderException(
        'Gagal mengubah status order. Periksa koneksi Anda.',
      );
    }
  }

  /// Batalkan order oleh mitra (hanya saat diambil_mitra / menuju_lokasi).
  /// Alasan wajib. Order kembali ke menunggu_mitra, data mitra & biaya jarak
  /// di-reset (migrasi 2 C8).
  Future<Order> batalkanOrderMitra({
    required String orderId,
    required String alasan,
  }) async {
    _requireUid();
    final trimmed = alasan.trim();
    if (trimmed.isEmpty) {
      throw const MitraOrderException('Alasan pembatalan wajib diisi.');
    }
    try {
      final row = await _client.rpc(
        'batalkan_order_mitra',
        params: {
          'p_order_id': orderId,
          'p_alasan': trimmed,
        },
      );
      return Order.fromJson(Map<String, dynamic>.from(row as Map));
    } on PostgrestException catch (e) {
      throw MitraOrderException(
        e.message.isEmpty ? 'Gagal membatalkan order.' : e.message,
      );
    } on FormatException catch (e) {
      throw MitraOrderException('Data order tidak valid: ${e.message}');
    } catch (_) {
      throw const MitraOrderException(
        'Gagal membatalkan order. Periksa koneksi Anda.',
      );
    }
  }

  /// Helper: apakah argumen route adalah OrderPublic (mode A) atau Order
  /// (mode B). Diletakkan di sini agar Screen tidak perlu tahu detail tipe?
  /// Tidak — ini bukan tugas Repository. Akan ditangani Screen/Provider.
  // (dihapus — tidak dipakai)
}
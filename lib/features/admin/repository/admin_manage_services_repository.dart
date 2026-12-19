import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/service.dart';
import '../../../models/service_addon.dart';

/// Error yang dilempar Repository agar Provider bisa menampilkan pesan
/// berbahasa Indonesia di ErrorState / SnackBar.
class AdminManageServicesException implements Exception {
  const AdminManageServicesException(this.message);

  final String message;

  @override
  String toString() => 'AdminManageServicesException: $message';
}

/// Repository Admin: Kelola Layanan & Tarif (Screen 20).
///
/// Tanggung jawab:
/// - baca semua services + service_addons (Admin RLS)
/// - CRUD services + service_addons (RLS admin)
/// - petakan error Postgrest (unique_violation 23505, foreign_key 23503)
///   ke pesan ramah
///
/// Tidak ada RPC khusus (DATABASE.md §3: Admin CRUD langsung via RLS).
/// Tidak memanggil Supabase dari Screen.
class AdminManageServicesRepository {
  AdminManageServicesRepository(this._client);

  final SupabaseClient _client;

  String _requireUid() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw const AdminManageServicesException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  // ---------------------------------------------------------------------
  // Baca
  // ---------------------------------------------------------------------

  Future<List<Service>> fetchServices() async {
    _requireUid();
    try {
      final rows = await _client.from('services').select().order('nama');
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      return list.map(Service.fromJson).toList(growable: false);
    } on PostgrestException catch (e) {
      throw AdminManageServicesException(
        e.message.isEmpty ? 'Gagal memuat layanan.' : e.message,
      );
    } on FormatException catch (e) {
      throw AdminManageServicesException('Data layanan tidak valid: ${e.message}');
    } catch (_) {
      throw const AdminManageServicesException(
        'Gagal memuat layanan. Periksa koneksi Anda.',
      );
    }
  }

  Future<List<ServiceAddon>> fetchAddons() async {
    _requireUid();
    try {
      final rows = await _client.from('service_addons').select().order('nama');
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      return list.map(ServiceAddon.fromJson).toList(growable: false);
    } on PostgrestException catch (e) {
      throw AdminManageServicesException(
        e.message.isEmpty ? 'Gagal memuat add-on.' : e.message,
      );
    } on FormatException catch (e) {
      throw AdminManageServicesException('Data add-on tidak valid: ${e.message}');
    } catch (_) {
      throw const AdminManageServicesException(
        'Gagal memuat add-on. Periksa koneksi Anda.',
      );
    }
  }

  // ---------------------------------------------------------------------
  // CRUD layanan
  // ---------------------------------------------------------------------

  Future<Service> createService({
    required String nama,
    String? deskripsi,
    required int tarifDasar,
    required ServiceUnit satuan,
    required bool aktif,
  }) async {
    _requireUid();
    try {
      final row = await _client
          .from('services')
          .insert({
            'nama': nama.trim(),
            'deskripsi': deskripsi?.trim(),
            'tarif_dasar': tarifDasar,
            'satuan': satuan.toJson(),
            'aktif': aktif,
          })
          .select()
          .single();
      return Service.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw _mapPostgrest(e, 'Gagal menambah layanan.');
    } on FormatException catch (e) {
      throw AdminManageServicesException('Data layanan tidak valid: ${e.message}');
    } catch (_) {
      throw const AdminManageServicesException(
        'Gagal menambah layanan. Periksa koneksi Anda.',
      );
    }
  }

  Future<Service> updateService({
    required String id,
    required String nama,
    String? deskripsi,
    required int tarifDasar,
    required ServiceUnit satuan,
    required bool aktif,
  }) async {
    _requireUid();
    try {
      final row = await _client
          .from('services')
          .update({
            'nama': nama.trim(),
            'deskripsi': deskripsi?.trim(),
            'tarif_dasar': tarifDasar,
            'satuan': satuan.toJson(),
            'aktif': aktif,
          })
          .eq('id', id)
          .select()
          .single();
      return Service.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw _mapPostgrest(e, 'Gagal memperbarui layanan.');
    } on FormatException catch (e) {
      throw AdminManageServicesException('Data layanan tidak valid: ${e.message}');
    } catch (_) {
      throw const AdminManageServicesException(
        'Gagal memperbarui layanan. Periksa koneksi Anda.',
      );
    }
  }

  Future<void> deleteService(String id) async {
    _requireUid();
    try {
      await _client.from('services').delete().eq('id', id);
    } on PostgrestException catch (e) {
      throw _mapPostgrest(e, 'Gagal menghapus layanan.');
    } catch (_) {
      throw const AdminManageServicesException(
        'Gagal menghapus layanan. Periksa koneksi Anda.',
      );
    }
  }

  Future<Service> toggleServiceAktif(Service service, bool aktif) async {
    return updateService(
      id: service.id,
      nama: service.nama,
      deskripsi: service.deskripsi,
      tarifDasar: service.tarifDasar,
      satuan: service.satuan,
      aktif: aktif,
    );
  }

  // ---------------------------------------------------------------------
  // CRUD add-on
  // ---------------------------------------------------------------------

  Future<ServiceAddon> createAddon({
    required String nama,
    required int harga,
    required bool aktif,
  }) async {
    _requireUid();
    try {
      final row = await _client
          .from('service_addons')
          .insert({
            'nama': nama.trim(),
            'harga': harga,
            'aktif': aktif,
          })
          .select()
          .single();
      return ServiceAddon.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw _mapPostgrest(e, 'Gagal menambah add-on.');
    } on FormatException catch (e) {
      throw AdminManageServicesException('Data add-on tidak valid: ${e.message}');
    } catch (_) {
      throw const AdminManageServicesException(
        'Gagal menambah add-on. Periksa koneksi Anda.',
      );
    }
  }

  Future<ServiceAddon> updateAddon({
    required String id,
    required String nama,
    required int harga,
    required bool aktif,
  }) async {
    _requireUid();
    try {
      final row = await _client
          .from('service_addons')
          .update({
            'nama': nama.trim(),
            'harga': harga,
            'aktif': aktif,
          })
          .eq('id', id)
          .select()
          .single();
      return ServiceAddon.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw _mapPostgrest(e, 'Gagal memperbarui add-on.');
    } on FormatException catch (e) {
      throw AdminManageServicesException('Data add-on tidak valid: ${e.message}');
    } catch (_) {
      throw const AdminManageServicesException(
        'Gagal memperbarui add-on. Periksa koneksi Anda.',
      );
    }
  }

  Future<void> deleteAddon(String id) async {
    _requireUid();
    try {
      await _client.from('service_addons').delete().eq('id', id);
    } on PostgrestException catch (e) {
      throw _mapPostgrest(e, 'Gagal menghapus add-on.');
    } catch (_) {
      throw const AdminManageServicesException(
        'Gagal menghapus add-on. Periksa koneksi Anda.',
      );
    }
  }

  Future<ServiceAddon> toggleAddonAktif(ServiceAddon addon, bool aktif) async {
    return updateAddon(
      id: addon.id,
      nama: addon.nama,
      harga: addon.harga,
      aktif: aktif,
    );
  }

  // ---------------------------------------------------------------------
  // Error mapping
  // ---------------------------------------------------------------------

  /// Petakan PostgrestException ke pesan ramah:
  /// - 23505 unique_violation -> "Nama ... sudah digunakan."
  /// - 23503 foreign_key_violation -> "Tidak dapat dihapus karena sudah
  ///   digunakan pada order. Nonaktifkan saja."
  /// - selain itu -> e.message (atau fallback)
  AdminManageServicesException _mapPostgrest(
    PostgrestException e,
    String fallback,
  ) {
    final code = e.code;
    if (code == '23505') {
      return const AdminManageServicesException(
        'Nama sudah digunakan. Gunakan nama lain.',
      );
    }
    if (code == '23503') {
      return const AdminManageServicesException(
        'Tidak dapat dihapus karena sudah digunakan pada order. '
        'Nonaktifkan saja.',
      );
    }
    return AdminManageServicesException(
      e.message.isEmpty ? fallback : e.message,
    );
  }
}
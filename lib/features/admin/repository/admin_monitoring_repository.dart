import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/complaint.dart';
import '../../../models/mitra_cancel_log.dart';
import '../../../models/order.dart';

/// Error yang dilempar Repository agar Provider bisa menampilkan pesan
/// berbahasa Indonesia di ErrorState / SnackBar.
class AdminMonitoringException implements Exception {
  const AdminMonitoringException(this.message);

  final String message;

  @override
  String toString() => 'AdminMonitoringException: $message';
}

/// Bundel data monitoring: order, komplain, catatan pembatalan mitra,
/// plus map pendukung (kode order, nama pengguna).
typedef AdminMonitoringBundle = ({
  List<Order> orders,
  List<Complaint> complaints,
  List<MitraCancelLog> cancelLogs,
  Map<String, String> orderKodeById,
  Map<String, String> profileNamaById,
});

/// Repository Admin: Monitoring Transaksi & Komplain (Screen 21).
///
/// Tanggung jawab:
/// - baca semua orders (RLS orders_select: is_admin())
/// - baca semua complaints (RLS complaints_select: is_admin())
/// - baca semua mitra_cancel_log (RLS cancel_select: is_admin())
/// - baca map kode order (orders id -> kode_order) dan nama profil
///   (profiles id -> nama) secara terpisah (defensif, bukan join relasi)
/// - rpc('tanggapi_komplain', {p_complaint_id, p_tindakan, p_tanggapan})
///
/// Tidak ada RPC untuk baca monitoring (RLS Admin). Tidak memanggil
/// Supabase dari Screen.
class AdminMonitoringRepository {
  AdminMonitoringRepository(this._client);

  final SupabaseClient _client;

  String _requireUid() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw const AdminMonitoringException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  // ---------------------------------------------------------------------
  // Baca
  // ---------------------------------------------------------------------

  /// Ambil bundel monitoring: orders, complaints, cancelLogs, map kode order,
  /// map nama profil.
  Future<AdminMonitoringBundle> fetchBundle() async {
    _requireUid();
    try {
      final orderRows = await _client
          .from('orders')
          .select()
          .order('created_at', ascending: false);
      final orders = List<Map<String, dynamic>>.from(
        (orderRows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      ).map(Order.fromJson).toList(growable: false);

      final complaintRows = await _client
          .from('complaints')
          .select()
          .order('created_at', ascending: false);
      final complaints = List<Map<String, dynamic>>.from(
        (complaintRows as List).map(
          (e) => Map<String, dynamic>.from(e as Map),
        ),
      ).map(Complaint.fromJson).toList(growable: false);

      final cancelRows = await _client
          .from('mitra_cancel_log')
          .select()
          .order('created_at', ascending: false);
      final cancelLogs = List<Map<String, dynamic>>.from(
        (cancelRows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      ).map(MitraCancelLog.fromJson).toList(growable: false);

      // Map kode order: orders id -> kode_order (defensif, query terpisah).
      final orderKodeById = <String, String>{};
      for (final o in orders) {
        orderKodeById[o.id] = o.kodeOrder;
      }

      // Map nama profil: kumpulkan id yang dibutuhkan dari complaint
      // (pelapor_id) dan cancel log (mitra_id).
      final profileIds = <String>{};
      for (final c in complaints) {
        if (c.pelaporId.isNotEmpty) profileIds.add(c.pelaporId);
      }
      for (final l in cancelLogs) {
        if (l.mitraId.isNotEmpty) profileIds.add(l.mitraId);
      }

      final profileNamaById = <String, String>{};
      if (profileIds.isNotEmpty) {
        final profileRows = await _client
            .from('profiles')
            .select('id, nama')
            .inFilter('id', profileIds.toList());
        for (final row in (profileRows as List)) {
          final map = Map<String, dynamic>.from(row as Map);
          final id = map['id'] as String?;
          final nama = map['nama'] as String?;
          if (id != null && nama != null) {
            profileNamaById[id] = nama;
          }
        }
      }

      return (
        orders: orders,
        complaints: complaints,
        cancelLogs: cancelLogs,
        orderKodeById: orderKodeById,
        profileNamaById: profileNamaById,
      );
    } on PostgrestException catch (e) {
      throw AdminMonitoringException(
        e.message.isEmpty ? 'Gagal memuat data monitoring.' : e.message,
      );
    } on FormatException catch (e) {
      throw AdminMonitoringException('Data monitoring tidak valid: ${e.message}');
    } catch (_) {
      throw const AdminMonitoringException(
        'Gagal memuat data monitoring. Periksa koneksi Anda.',
      );
    }
  }

  // ---------------------------------------------------------------------
  // Aksi
  // ---------------------------------------------------------------------

  /// Tanggapi komplain lewat RPC tanggapi_komplain.
  /// [tindakan] salah satu: ditolak, peringatan_mitra, suspend_mitra,
  /// koreksi_harga, dispute. [tanggapan] wajib.
  Future<Complaint> tanggapiKomplain({
    required String complaintId,
    required ComplaintAction tindakan,
    required String tanggapan,
  }) async {
    _requireUid();
    final trimmed = tanggapan.trim();
    if (trimmed.isEmpty) {
      throw const AdminMonitoringException('Tanggapan wajib diisi.');
    }
    try {
      final row = await _client.rpc(
        'tanggapi_komplain',
        params: {
          'p_complaint_id': complaintId,
          'p_tindakan': tindakan.toJson(),
          'p_tanggapan': trimmed,
        },
      );
      return Complaint.fromJson(Map<String, dynamic>.from(row as Map));
    } on PostgrestException catch (e) {
      // Pesan RPC sudah berbahasa Indonesia (mis. "Hanya Admin yang dapat
      // menanggapi komplain", "Tindakan tidak valid", "Tanggapan wajib
      // diisi", "Komplain tidak ditemukan"). Diteruskan apa adanya.
      throw AdminMonitoringException(
        e.message.isEmpty ? 'Gagal menanggapi komplain.' : e.message,
      );
    } on FormatException catch (e) {
      throw AdminMonitoringException('Data komplain tidak valid: ${e.message}');
    } catch (_) {
      throw const AdminMonitoringException(
        'Gagal menanggapi komplain. Periksa koneksi Anda.',
      );
    }
  }
}
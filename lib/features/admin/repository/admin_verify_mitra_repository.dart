import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/mitra_document.dart';
import '../../../models/profile.dart';
import '../verify_mitra/admin_verify_item.dart';

/// Error yang dilempar Repository agar Provider bisa menampilkan pesan
/// berbahasa Indonesia di ErrorState / SnackBar.
class AdminVerifyMitraException implements Exception {
  const AdminVerifyMitraException(this.message);

  final String message;

  @override
  String toString() => 'AdminVerifyMitraException: $message';
}

/// Repository Admin: Verifikasi Mitra (Screen 19).
///
/// Tanggung jawab:
/// - baca semua mitra_documents (RLS docs_select_admin)
/// - baca profil mitra terkait (RLS profiles_select_admin)
/// - signed URL dokumen di bucket mitra-docs (private, Admin boleh baca)
/// - approve / reject dokumen (update status + catatan_admin; RLS
///   docs_update_admin; trigger sync_mitra_verified menyalakan/mematikan
///   is_verified)
/// - suspend / aktifkan mitra (update profiles.is_suspended; RLS
///   profiles_update_admin)
///
/// Tidak ada RPC khusus untuk aksi ini (DATABASE.md §3: Admin update
/// langsung via RLS). Tidak memanggil Supabase dari Screen.
class AdminVerifyMitraRepository {
  AdminVerifyMitraRepository(this._client);

  final SupabaseClient _client;

  static const String _docsBucket = 'mitra-docs';

  String _requireUid() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw const AdminVerifyMitraException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  // ---------------------------------------------------------------------
  // Baca
  // ---------------------------------------------------------------------

  /// Ambil semua dokumen mitra (terbaru dulu) + profil mitra terkait.
  /// Query terpisah (bukan join relasi) agar tidak bergantung nama FK.
  Future<List<AdminVerifyItem>> fetchAllItems() async {
    _requireUid();
    try {
      final docRows = await _client
          .from('mitra_documents')
          .select()
          .order('created_at', ascending: false);
      final docs = List<Map<String, dynamic>>.from(
        (docRows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      if (docs.isEmpty) return const [];

      // Rows are newest-first; retain only the latest submission for each
      // mitra so older pending documents cannot be actioned.
      final latestDocByMitra = <String, Map<String, dynamic>>{};
      for (final row in docs) {
        final id = row['mitra_id'];
        if (id is! String || id.isEmpty) {
          throw const FormatException(
            'Data pengajuan tidak memiliki ID mitra yang valid.',
          );
        }
        latestDocByMitra.putIfAbsent(id, () => row);
      }

      final profileById = <String, Profile>{};
      if (latestDocByMitra.isNotEmpty) {
        final profileRows = await _client
            .from('profiles')
            .select()
            .inFilter('id', latestDocByMitra.keys.toList());
        for (final row in (profileRows as List)) {
          final map = Map<String, dynamic>.from(row as Map);
          final profile = Profile.fromJson(map);
          profileById[profile.id] = profile;
        }
      }

      final items = <AdminVerifyItem>[];
      for (final row in latestDocByMitra.values) {
        final doc = MitraDocument.fromJson(row);
        items.add((doc: doc, mitra: profileById[doc.mitraId]));
      }
      return items;
    } on PostgrestException catch (e) {
      throw AdminVerifyMitraException(
        e.message.isEmpty ? 'Gagal memuat data verifikasi mitra.' : e.message,
      );
    } on FormatException catch (e) {
      throw AdminVerifyMitraException(
        'Data verifikasi tidak valid: ${e.message}',
      );
    } catch (_) {
      throw const AdminVerifyMitraException(
        'Gagal memuat data verifikasi mitra. Periksa koneksi Anda.',
      );
    }
  }

  /// Signed URL untuk dokumen di bucket mitra-docs (private). Null bila path
  /// null/kosong.
  Future<String?> createDocSignedUrl(String? path) async {
    if (path == null || path.trim().isEmpty) return null;
    try {
      return await _client.storage
          .from(_docsBucket)
          .createSignedUrl(path, 60 * 5);
    } on StorageException catch (e) {
      throw AdminVerifyMitraException(
        e.message.isEmpty ? 'Gagal memuat dokumen.' : e.message,
      );
    } catch (_) {
      throw const AdminVerifyMitraException(
        'Gagal memuat dokumen. Periksa koneksi Anda.',
      );
    }
  }

  // ---------------------------------------------------------------------
  // Aksi dokumen
  // ---------------------------------------------------------------------

  /// Setujui dokumen. Trigger DB menyalakan profiles.is_verified.
  Future<void> approveDocument(String docId) async {
    _requireUid();
    try {
      await _client
          .from('mitra_documents')
          .update({'status': 'approved'})
          .eq('id', docId);
    } on PostgrestException catch (e) {
      throw AdminVerifyMitraException(
        e.message.isEmpty ? 'Gagal menyetujui dokumen.' : e.message,
      );
    } catch (_) {
      throw const AdminVerifyMitraException(
        'Gagal menyetujui dokumen. Periksa koneksi Anda.',
      );
    }
  }

  /// Tolak dokumen. Alasan wajib (constraint chk_rejected_wajib_alasan).
  /// Trigger DB mematikan profiles.is_verified dan is_online.
  Future<void> rejectDocument(String docId, String alasan) async {
    _requireUid();
    final trimmed = alasan.trim();
    if (trimmed.isEmpty) {
      throw const AdminVerifyMitraException('Alasan penolakan wajib diisi.');
    }
    try {
      await _client
          .from('mitra_documents')
          .update({'status': 'rejected', 'catatan_admin': trimmed})
          .eq('id', docId);
    } on PostgrestException catch (e) {
      throw AdminVerifyMitraException(
        e.message.isEmpty ? 'Gagal menolak dokumen.' : e.message,
      );
    } catch (_) {
      throw const AdminVerifyMitraException(
        'Gagal menolak dokumen. Periksa koneksi Anda.',
      );
    }
  }

  // ---------------------------------------------------------------------
  // Aksi mitra
  // ---------------------------------------------------------------------

  /// Tangguhkan mitra: is_suspended = true, is_online = false.
  Future<void> suspendMitra(String mitraId) async {
    _requireUid();
    try {
      await _client
          .from('profiles')
          .update({'is_suspended': true, 'is_online': false})
          .eq('id', mitraId);
    } on PostgrestException catch (e) {
      throw AdminVerifyMitraException(
        e.message.isEmpty ? 'Gagal menangguhkan mitra.' : e.message,
      );
    } catch (_) {
      throw const AdminVerifyMitraException(
        'Gagal menangguhkan mitra. Periksa koneksi Anda.',
      );
    }
  }

  /// Aktifkan kembali mitra: is_suspended = false (is_online dibiarkan).
  Future<void> activateMitra(String mitraId) async {
    _requireUid();
    try {
      await _client
          .from('profiles')
          .update({'is_suspended': false})
          .eq('id', mitraId);
    } on PostgrestException catch (e) {
      throw AdminVerifyMitraException(
        e.message.isEmpty ? 'Gagal mengaktifkan mitra.' : e.message,
      );
    } catch (_) {
      throw const AdminVerifyMitraException(
        'Gagal mengaktifkan mitra. Periksa koneksi Anda.',
      );
    }
  }
}

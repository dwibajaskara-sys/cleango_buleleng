import 'package:flutter/foundation.dart';

import '../../../models/mitra_document.dart';
import '../repository/admin_verify_mitra_repository.dart';
import '../verify_mitra/admin_verify_item.dart';

/// Kondisi tampilan Screen 19.
enum AdminVerifyMitraViewState { loading, error, data }

/// Filter daftar pengajuan.
enum AdminVerifyFilter { menunggu, approved, rejected }

/// Provider Admin: Verifikasi Mitra (Screen 19).
///
/// Alur: Screen -> Provider -> Repository -> Supabase (AGENTS.md §2).
/// Aksi approve/reject/suspend/activate dilakukan di sini setelah validasi
/// ringan; Repository yang mengeksekusi update via RLS Admin.
class AdminVerifyMitraProvider extends ChangeNotifier {
  AdminVerifyMitraProvider({required this._repository});

  final AdminVerifyMitraRepository _repository;

  AdminVerifyMitraViewState _state = AdminVerifyMitraViewState.loading;
  String? _errorMessage;
  List<AdminVerifyItem> _allItems = const [];
  AdminVerifyFilter _filter = AdminVerifyFilter.menunggu;
  bool _isRefreshing = false;
  String? _processingDocId;
  String? _processingMitraId;
  bool _disposed = false;

  // ---- Getters ----
  AdminVerifyMitraViewState get state => _state;
  String? get errorMessage => _errorMessage;
  List<AdminVerifyItem> get allItems => _allItems;
  AdminVerifyFilter get filter => _filter;
  bool get isRefreshing => _isRefreshing;
  String? get processingDocId => _processingDocId;
  String? get processingMitraId => _processingMitraId;

  /// Daftar item sesuai filter aktif (status dokumen).
  List<AdminVerifyItem> get items {
    final target = switch (_filter) {
      AdminVerifyFilter.menunggu => MitraDocumentStatus.menunggu,
      AdminVerifyFilter.approved => MitraDocumentStatus.approved,
      AdminVerifyFilter.rejected => MitraDocumentStatus.rejected,
    };
    return _allItems.where((i) => i.doc.status == target).toList();
  }

  int countFor(AdminVerifyFilter f) {
    final target = switch (f) {
      AdminVerifyFilter.menunggu => MitraDocumentStatus.menunggu,
      AdminVerifyFilter.approved => MitraDocumentStatus.approved,
      AdminVerifyFilter.rejected => MitraDocumentStatus.rejected,
    };
    return _allItems.where((i) => i.doc.status == target).length;
  }

  Future<({String? ktp, String? diri})> loadDocumentUrls(
    MitraDocument doc,
  ) async {
    final ktp = await _repository.createDocSignedUrl(doc.fotoKtpUrl);
    final diri = await _repository.createDocSignedUrl(doc.fotoDiriUrl);
    return (ktp: ktp, diri: diri);
  }

  // ---------------------------------------------------------------------
  // Load / filter / refresh
  // ---------------------------------------------------------------------

  Future<void> load() async {
    _state = AdminVerifyMitraViewState.loading;
    _errorMessage = null;
    _safeNotify();
    await _fetchItems();
  }

  Future<void> _fetchItems() async {
    try {
      final items = await _repository.fetchAllItems();
      _allItems = items;
      _state = AdminVerifyMitraViewState.data;
      _errorMessage = null;
    } on AdminVerifyMitraException catch (e) {
      _errorMessage = e.message;
      _state = AdminVerifyMitraViewState.error;
    } catch (_) {
      _errorMessage =
          'Gagal memuat data verifikasi mitra. Periksa koneksi Anda.';
      _state = AdminVerifyMitraViewState.error;
    }
    _safeNotify();
  }

  void setFilter(AdminVerifyFilter f) {
    if (_filter == f) return;
    _filter = f;
    _safeNotify();
  }

  Future<void> refresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    _safeNotify();
    try {
      await _fetchItems();
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  // ---------------------------------------------------------------------
  // Aksi dokumen
  // ---------------------------------------------------------------------

  /// Setujui dokumen. Mengembalikan true bila sukses.
  Future<bool> approve(String docId) async {
    if (_processingDocId != null) return false;
    _processingDocId = docId;
    _errorMessage = null;
    _safeNotify();
    try {
      await _repository.approveDocument(docId);
      await _fetchItems();
      return true;
    } on AdminVerifyMitraException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menyetujui dokumen. Periksa koneksi Anda.';
      return false;
    } finally {
      _processingDocId = null;
      _safeNotify();
    }
  }

  /// Tolak dokumen. Alasan wajib (validasi di sini + constraint DB).
  Future<bool> reject(String docId, String alasan) async {
    if (_processingDocId != null) return false;
    final trimmed = alasan.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Alasan penolakan wajib diisi.';
      _safeNotify();
      return false;
    }
    _processingDocId = docId;
    _errorMessage = null;
    _safeNotify();
    try {
      await _repository.rejectDocument(docId, trimmed);
      await _fetchItems();
      return true;
    } on AdminVerifyMitraException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menolak dokumen. Periksa koneksi Anda.';
      return false;
    } finally {
      _processingDocId = null;
      _safeNotify();
    }
  }

  // ---------------------------------------------------------------------
  // Aksi mitra
  // ---------------------------------------------------------------------

  Future<bool> suspendMitra(String mitraId) async {
    if (_processingMitraId != null) return false;
    _processingMitraId = mitraId;
    _errorMessage = null;
    _safeNotify();
    try {
      await _repository.suspendMitra(mitraId);
      await _fetchItems();
      return true;
    } on AdminVerifyMitraException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menangguhkan mitra. Periksa koneksi Anda.';
      return false;
    } finally {
      _processingMitraId = null;
      _safeNotify();
    }
  }

  Future<bool> activateMitra(String mitraId) async {
    if (_processingMitraId != null) return false;
    _processingMitraId = mitraId;
    _errorMessage = null;
    _safeNotify();
    try {
      await _repository.activateMitra(mitraId);
      await _fetchItems();
      return true;
    } on AdminVerifyMitraException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengaktifkan mitra. Periksa koneksi Anda.';
      return false;
    } finally {
      _processingMitraId = null;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

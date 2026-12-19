import 'package:flutter/foundation.dart';

import '../../../models/service.dart';
import '../../../models/service_addon.dart';
import '../repository/admin_manage_services_repository.dart';

/// Kondisi tampilan Screen 20.
enum AdminManageServicesViewState { loading, error, data }

/// Provider Admin: Kelola Layanan & Tarif (Screen 20).
///
/// Alur: Screen -> Provider -> Repository -> Supabase (AGENTS.md §2).
/// Validasi ringan (nama tidak kosong, tarif/harga >= 0, deskripsi <= 300)
/// dilakukan di sini sebelum memanggil Repository. Error unique/FK sudah
/// dipetakan Repository ke pesan ramah.
class AdminManageServicesProvider extends ChangeNotifier {
  AdminManageServicesProvider({required this._repository});

  final AdminManageServicesRepository _repository;

  AdminManageServicesViewState _state = AdminManageServicesViewState.loading;
  String? _errorMessage;
  List<Service> _services = const [];
  List<ServiceAddon> _addons = const [];
  bool _isRefreshing = false;
  bool _isSubmitting = false;
  String? _processingId;
  bool _disposed = false;

  // ---- Getters ----
  AdminManageServicesViewState get state => _state;
  String? get errorMessage => _errorMessage;
  List<Service> get services => _services;
  List<ServiceAddon> get addons => _addons;
  bool get isRefreshing => _isRefreshing;
  bool get isSubmitting => _isSubmitting;
  String? get processingId => _processingId;

  // ---------------------------------------------------------------------
  // Load / refresh
  // ---------------------------------------------------------------------

  Future<void> load() async {
    _state = AdminManageServicesViewState.loading;
    _errorMessage = null;
    _safeNotify();
    await _fetchAll();
  }

  Future<void> _fetchAll() async {
    try {
      final services = await _repository.fetchServices();
      final addons = await _repository.fetchAddons();
      _services = services;
      _addons = addons;
      _state = AdminManageServicesViewState.data;
      _errorMessage = null;
    } on AdminManageServicesException catch (e) {
      _errorMessage = e.message;
      _state = AdminManageServicesViewState.error;
    } catch (_) {
      _errorMessage = 'Gagal memuat data layanan. Periksa koneksi Anda.';
      _state = AdminManageServicesViewState.error;
    }
    _safeNotify();
  }

  Future<void> refresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    _safeNotify();
    try {
      await _fetchAll();
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  // ---------------------------------------------------------------------
  // CRUD layanan
  // ---------------------------------------------------------------------

  Future<bool> createService({
    required String nama,
    String? deskripsi,
    required int tarifDasar,
    required ServiceUnit satuan,
    required bool aktif,
  }) async {
    final err = _validateServiceInput(
      nama: nama,
      deskripsi: deskripsi,
      tarifDasar: tarifDasar,
    );
    if (err != null) {
      _errorMessage = err;
      _safeNotify();
      return false;
    }
    return _runSubmit(() async {
      await _repository.createService(
        nama: nama,
        deskripsi: deskripsi,
        tarifDasar: tarifDasar,
        satuan: satuan,
        aktif: aktif,
      );
      await _fetchAll();
    });
  }

  Future<bool> updateService({
    required String id,
    required String nama,
    String? deskripsi,
    required int tarifDasar,
    required ServiceUnit satuan,
    required bool aktif,
  }) async {
    final err = _validateServiceInput(
      nama: nama,
      deskripsi: deskripsi,
      tarifDasar: tarifDasar,
    );
    if (err != null) {
      _errorMessage = err;
      _safeNotify();
      return false;
    }
    return _runSubmit(() async {
      await _repository.updateService(
        id: id,
        nama: nama,
        deskripsi: deskripsi,
        tarifDasar: tarifDasar,
        satuan: satuan,
        aktif: aktif,
      );
      await _fetchAll();
    });
  }

  Future<bool> deleteService(String id) async {
    return _runProcessing(id, () async {
      await _repository.deleteService(id);
      await _fetchAll();
    });
  }

  Future<bool> toggleServiceAktif(Service service, bool aktif) async {
    return _runProcessing(service.id, () async {
      await _repository.toggleServiceAktif(service, aktif);
      await _fetchAll();
    });
  }

  // ---------------------------------------------------------------------
  // CRUD add-on
  // ---------------------------------------------------------------------

  Future<bool> createAddon({
    required String nama,
    required int harga,
    required bool aktif,
  }) async {
    final err = _validateAddonInput(nama: nama, harga: harga);
    if (err != null) {
      _errorMessage = err;
      _safeNotify();
      return false;
    }
    return _runSubmit(() async {
      await _repository.createAddon(nama: nama, harga: harga, aktif: aktif);
      await _fetchAll();
    });
  }

  Future<bool> updateAddon({
    required String id,
    required String nama,
    required int harga,
    required bool aktif,
  }) async {
    final err = _validateAddonInput(nama: nama, harga: harga);
    if (err != null) {
      _errorMessage = err;
      _safeNotify();
      return false;
    }
    return _runSubmit(() async {
      await _repository.updateAddon(
        id: id,
        nama: nama,
        harga: harga,
        aktif: aktif,
      );
      await _fetchAll();
    });
  }

  Future<bool> deleteAddon(String id) async {
    return _runProcessing(id, () async {
      await _repository.deleteAddon(id);
      await _fetchAll();
    });
  }

  Future<bool> toggleAddonAktif(ServiceAddon addon, bool aktif) async {
    return _runProcessing(addon.id, () async {
      await _repository.toggleAddonAktif(addon, aktif);
      await _fetchAll();
    });
  }

  // ---------------------------------------------------------------------
  // Helper internal
  // ---------------------------------------------------------------------

  String? _validateServiceInput({
    required String nama,
    String? deskripsi,
    required int tarifDasar,
  }) {
    if (nama.trim().isEmpty) return 'Nama layanan wajib diisi.';
    if (tarifDasar < 0) return 'Tarif dasar tidak boleh negatif.';
    if (deskripsi != null && deskripsi.length > 300) {
      return 'Deskripsi maksimal 300 karakter.';
    }
    return null;
  }

  String? _validateAddonInput({required String nama, required int harga}) {
    if (nama.trim().isEmpty) return 'Nama add-on wajib diisi.';
    if (harga < 0) return 'Harga add-on tidak boleh negatif.';
    return null;
  }

  /// Jalankan aksi submit (create/update). Flag `_isSubmitting` global.
  Future<bool> _runSubmit(Future<void> Function() action) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _errorMessage = null;
    _safeNotify();
    try {
      await action();
      return true;
    } on AdminManageServicesException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menyimpan data. Periksa koneksi Anda.';
      return false;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  /// Jalankan aksi per-item (delete/toggle) dengan `_processingId`.
  Future<bool> _runProcessing(
    String id,
    Future<void> Function() action,
  ) async {
    if (_processingId != null) return false;
    _processingId = id;
    _errorMessage = null;
    _safeNotify();
    try {
      await action();
      return true;
    } on AdminManageServicesException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal memproses data. Periksa koneksi Anda.';
      return false;
    } finally {
      _processingId = null;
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
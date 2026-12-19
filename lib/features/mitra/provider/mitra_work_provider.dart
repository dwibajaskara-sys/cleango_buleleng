import 'package:flutter/foundation.dart';

import '../../../core/utils/image_watermark.dart';
import '../../../models/order.dart';
import '../repository/mitra_work_repository.dart';
import '../work/mitra_work_photo_picker.dart';

/// Kondisi tampilan Halaman Kerja.
enum MitraWorkViewState { loading, error, data }

/// Provider Halaman Kerja Mitra (Screen 16).
///
/// Alur unggah foto (sebelum/sesudah):
///   pick kamera -> cek ukuran <= 5 MB -> rpc server_time ->
///   ImageWatermark.apply(JPEG) -> upload storage -> rpc simpan_foto_kerja
///   -> reload order + signed URL
///
/// Watermark memakai waktu server (BUKAN jam perangkat) — ARCHITECTURE §9.
/// Provider TIDAK memanggil Supabase langsung; lewat MitraWorkRepository.
class MitraWorkProvider extends ChangeNotifier {
  MitraWorkProvider({
    required this._repository,
    required this._photoPicker,
  });

  final MitraWorkRepository _repository;
  final MitraWorkPhotoPicker _photoPicker;

  static const int _maxBytes = 5 * 1024 * 1024; // 5 MB (bucket limit)

  MitraWorkViewState _state = MitraWorkViewState.loading;
  String? _errorMessage;
  Order? _order;
  String? _fotoSebelumSignedUrl;
  String? _fotoSesudahSignedUrl;
  bool _isUploadingSebelum = false;
  bool _isUploadingSesudah = false;
  bool _isRefreshing = false;
  bool _disposed = false;

  // ---- Getters ----
  MitraWorkViewState get state => _state;
  String? get errorMessage => _errorMessage;
  Order? get order => _order;
  String? get fotoSebelumSignedUrl => _fotoSebelumSignedUrl;
  String? get fotoSesudahSignedUrl => _fotoSesudahSignedUrl;
  bool get isUploadingSebelum => _isUploadingSebelum;
  bool get isUploadingSesudah => _isUploadingSesudah;
  bool get isRefreshing => _isRefreshing;

  /// Boleh unggah foto sebelum saat status menuju_lokasi atau dikerjakan.
  bool get canUploadSebelum {
    final s = _order?.status;
    return s == OrderStatus.menujuLokasi || s == OrderStatus.dikerjakan;
  }

  /// Boleh unggah foto sesudah hanya saat status dikerjakan.
  bool get canUploadSesudah => _order?.status == OrderStatus.dikerjakan;

  // ---------------------------------------------------------------------
  // Load / refresh
  // ---------------------------------------------------------------------

  Future<void> loadFromOrder(Order order) async {
    _order = order;
    _state = MitraWorkViewState.loading;
    _errorMessage = null;
    _safeNotify();
    await _reloadOrderData(order.id);
  }

  Future<void> _reloadOrderData(String orderId) async {
    try {
      final fresh = await _repository.fetchOrderById(orderId);
      _order = fresh;
      _fotoSebelumSignedUrl = await _repository
          .createOrderPhotoSignedUrl(fresh.fotoSebelumUrl);
      _fotoSesudahSignedUrl = await _repository
          .createOrderPhotoSignedUrl(fresh.fotoSesudahUrl);
      _state = MitraWorkViewState.data;
      _errorMessage = null;
    } on MitraWorkException catch (e) {
      _errorMessage = e.message;
      _state = MitraWorkViewState.error;
    } catch (_) {
      _errorMessage = 'Gagal memuat data halaman kerja. Periksa koneksi Anda.';
      _state = MitraWorkViewState.error;
    }
    _safeNotify();
  }

  Future<void> refresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    _safeNotify();
    try {
      final id = _order?.id;
      if (id != null) {
        await _reloadOrderData(id);
      }
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  // ---------------------------------------------------------------------
  // Upload foto
  // ---------------------------------------------------------------------

  /// Alur unggah foto sebelum. Mengembalikan true bila sukses.
  Future<bool> uploadFotoSebelum() async {
    if (_isUploadingSebelum) return false;
    final o = _order;
    if (o == null) return false;
    if (!canUploadSebelum) {
      _errorMessage =
          'Foto sebelum hanya bisa diunggah saat status menuju lokasi atau '
          'dikerjakan.';
      _safeNotify();
      return false;
    }
    return _uploadFlow(
      order: o,
      jenis: 'sebelum',
      setUploading: (v) => _isUploadingSebelum = v,
    );
  }

  /// Alur unggah foto sesudah. Mengembalikan true bila sukses.
  Future<bool> uploadFotoSesudah() async {
    if (_isUploadingSesudah) return false;
    final o = _order;
    if (o == null) return false;
    if (!canUploadSesudah) {
      _errorMessage =
          'Foto sesudah hanya bisa diunggah saat status dikerjakan.';
      _safeNotify();
      return false;
    }
    return _uploadFlow(
      order: o,
      jenis: 'sesudah',
      setUploading: (v) => _isUploadingSesudah = v,
    );
  }

  Future<bool> _uploadFlow({
    required Order order,
    required String jenis,
    required void Function(bool) setUploading,
  }) async {
    setUploading(true);
    _errorMessage = null;
    _safeNotify();
    try {
      // 1. Ambil foto dari kamera.
      final rawBytes = await _photoPicker.pickFromCamera();
      if (rawBytes == null) {
        // Pengguna membatalkan kamera: bukan error.
        return false;
      }
      if (rawBytes.isEmpty) {
        _errorMessage = 'Foto kosong atau tidak dapat dibaca.';
        return false;
      }

      // 2. Ambil waktu server (bukan jam perangkat).
      final serverTimeUtc = await _repository.fetchServerTimeUtc();

      // 3. Watermark -> JPEG.
      final watermarked = await ImageWatermark.apply(
        originalBytes: rawBytes,
        serverTimeUtc: serverTimeUtc,
        kodeOrder: order.kodeOrder,
        outputFormat: WatermarkOutputFormat.jpeg,
      );

      // 4. Cek ukuran <= 5 MB sebelum upload.
      if (watermarked.lengthInBytes > _maxBytes) {
        _errorMessage =
            'Foto terlalu besar (maks. 5 MB). Coba ambil ulang dari jarak '
            'yang lebih dekat.';
        return false;
      }

      // 5. Upload ke storage.
      final path = await _repository.uploadWorkPhoto(
        orderId: order.id,
        jenis: jenis,
        jpegBytes: watermarked,
      );

      // 6. Simpan path ke order lewat RPC.
      final updated = await _repository.simpanFotoKerja(
        orderId: order.id,
        jenis: jenis,
        path: path,
      );

      // 7. Reload data + signed URL.
      _order = updated;
      _safeNotify();
      await _reloadOrderData(updated.id);
      return true;
    } on MitraPhotoPickerException catch (e) {
      _errorMessage = e.message;
      return false;
    } on WatermarkException catch (e) {
      _errorMessage = e.message;
      return false;
    } on MitraWorkException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengunggah foto. Periksa koneksi Anda.';
      return false;
    } finally {
      setUploading(false);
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
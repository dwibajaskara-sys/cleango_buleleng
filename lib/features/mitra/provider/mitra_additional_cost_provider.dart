import 'package:flutter/foundation.dart';

import '../../../models/order.dart';
import '../repository/mitra_additional_cost_repository.dart';

/// Kondisi tampilan Screen 17.
enum MitraAdditionalCostViewState { loading, error, data }

/// Provider Ajukan Biaya Tambahan (Screen 17).
///
/// Alur: Screen -> Provider -> Repository -> Supabase (AGENTS.md §2).
/// Validasi bisnis (nominal > 0, <= batas, alasan wajib, status dikerjakan,
/// persetujuan_biaya == tidak_ada) dilakukan di Provider SEBELUM RPC; RPC
/// tetap lapis kedua di server.
class MitraAdditionalCostProvider extends ChangeNotifier {
  MitraAdditionalCostProvider({required this._repository});

  final MitraAdditionalCostRepository _repository;

  MitraAdditionalCostViewState _state = MitraAdditionalCostViewState.loading;
  String? _errorMessage;
  Order? _order;
  int _batasPersen = 50;
  bool _isSubmitting = false;
  bool _isRefreshing = false;
  bool _disposed = false;

  // ---- Getters ----
  MitraAdditionalCostViewState get state => _state;
  String? get errorMessage => _errorMessage;
  Order? get order => _order;
  int get batasPersen => _batasPersen;

  /// Batas maksimal nominal (rupiah) = estimasi_harga * batasPersen / 100.
  int get batasMaksimalRupiah {
    final o = _order;
    if (o == null) return 0;
    return (o.estimasiHarga * _batasPersen) ~/ 100;
  }

  /// Boleh mengajukan biaya tambahan: status dikerjakan dan belum pernah
  /// diajukan (persetujuan_biaya == tidak_ada).
  bool get canSubmit {
    final o = _order;
    if (o == null) return false;
    return o.status == OrderStatus.dikerjakan &&
        o.persetujuanBiaya == FeeApproval.tidakAda;
  }

  /// Apakah sudah pernah diajukan dan menunggu keputusan pelanggan.
  bool get isWaitingApproval =>
      _order?.persetujuanBiaya == FeeApproval.menunggu;

  bool get isSubmitting => _isSubmitting;
  bool get isRefreshing => _isRefreshing;

  // ---------------------------------------------------------------------
  // Load / refresh
  // ---------------------------------------------------------------------

  Future<void> loadFromOrder(Order order) async {
    _order = order;
    _state = MitraAdditionalCostViewState.loading;
    _errorMessage = null;
    _safeNotify();
    await _reloadData(order.id);
  }

  Future<void> _reloadData(String orderId) async {
    try {
      final batas = await _repository.fetchBatasPersen();
      final fresh = await _repository.fetchOrderById(orderId);
      _batasPersen = batas;
      _order = fresh;
      _state = MitraAdditionalCostViewState.data;
      _errorMessage = null;
    } on MitraAdditionalCostException catch (e) {
      _errorMessage = e.message;
      _state = MitraAdditionalCostViewState.error;
    } catch (_) {
      _errorMessage =
          'Gagal memuat data biaya tambahan. Periksa koneksi Anda.';
      _state = MitraAdditionalCostViewState.error;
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
        await _reloadData(id);
      }
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  // ---------------------------------------------------------------------
  // Submit
  // ---------------------------------------------------------------------

  /// Ajukan biaya tambahan. Mengembalikan true bila sukses.
  ///
  /// Validasi di sini (sebelum RPC):
  /// - canSubmit (status dikerjakan & belum pernah diajukan)
  /// - nominal > 0
  /// - nominal <= batasMaksimalRupiah
  /// - alasan tidak kosong
  Future<bool> submit({
    required int nominal,
    required String alasan,
  }) async {
    if (_isSubmitting) return false;
    _errorMessage = null;

    if (!canSubmit) {
      final o = _order;
      if (o == null) {
        _errorMessage = 'Data order tidak tersedia.';
      } else if (o.status != OrderStatus.dikerjakan) {
        _errorMessage =
            'Biaya tambahan hanya bisa diajukan saat status dikerjakan.';
      } else if (o.persetujuanBiaya != FeeApproval.tidakAda) {
        _errorMessage = 'Biaya tambahan sudah pernah diajukan untuk order ini.';
      } else {
        _errorMessage = 'Biaya tambahan tidak dapat diajukan saat ini.';
      }
      _safeNotify();
      return false;
    }

    if (nominal <= 0) {
      _errorMessage = 'Nominal harus lebih dari 0.';
      _safeNotify();
      return false;
    }
    if (nominal > batasMaksimalRupiah) {
      _errorMessage =
          'Biaya tambahan maksimal Rp$batasMaksimalRupiah '
          '($batasPersen% dari estimasi).';
      _safeNotify();
      return false;
    }
    final trimmedAlasan = alasan.trim();
    if (trimmedAlasan.isEmpty) {
      _errorMessage = 'Alasan wajib diisi.';
      _safeNotify();
      return false;
    }

    _isSubmitting = true;
    _safeNotify();
    try {
      final updated = await _repository.ajukanBiayaTambahan(
        orderId: _order!.id,
        nominal: nominal,
        alasan: trimmedAlasan,
      );
      _order = updated;
      _errorMessage = null;
      return true;
    } on MitraAdditionalCostException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage =
          'Gagal mengajukan biaya tambahan. Periksa koneksi Anda.';
      return false;
    } finally {
      _isSubmitting = false;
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
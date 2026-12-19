import 'package:flutter/foundation.dart';

import '../../../models/order.dart';
import '../../../models/rating.dart';
import '../repository/mitra_earnings_repository.dart';

/// Kondisi tampilan Screen 18.
enum MitraEarningsViewState { loading, error, data }

/// Provider Pendapatan, Rating & Riwayat Mitra (Screen 18).
///
/// Alur: Screen -> Provider -> Repository -> Supabase (AGENTS.md §2).
/// Data: order selesai milik mitra, rating milik mitra, map nama layanan.
/// Ringkasan (total pendapatan, rata-rata rating) dihitung di Provider.
class MitraEarningsProvider extends ChangeNotifier {
  MitraEarningsProvider({required this._repository});

  final MitraEarningsRepository _repository;

  MitraEarningsViewState _state = MitraEarningsViewState.loading;
  String? _errorMessage;
  List<Order> _completedOrders = const [];
  List<Rating> _ratings = const [];
  Map<String, String> _serviceNames = const {};
  Map<String, String> _orderKodeById = const {};
  bool _isRefreshing = false;
  bool _disposed = false;

  // ---- Getters ----
  MitraEarningsViewState get state => _state;
  String? get errorMessage => _errorMessage;
  List<Order> get completedOrders => _completedOrders;
  List<Rating> get ratings => _ratings;
  Map<String, String> get serviceNames => _serviceNames;
  Map<String, String> get orderKodeById => _orderKodeById;
  bool get isRefreshing => _isRefreshing;

  /// Total pendapatan = sum hargaFinal dari order selesai.
  int get totalPendapatan {
    var total = 0;
    for (final o in _completedOrders) {
      total += o.hargaFinal;
    }
    return total;
  }

  /// Jumlah order selesai.
  int get jumlahOrderSelesai => _completedOrders.length;

  /// Rata-rata pendapatan per order selesai (0 bila belum ada).
  int get rataRataPerOrder {
    if (_completedOrders.isEmpty) return 0;
    return totalPendapatan ~/ _completedOrders.length;
  }

  /// Rata-rata bintang rating (0.0 bila belum ada rating).
  double get ratingRata {
    if (_ratings.isEmpty) return 0.0;
    var total = 0;
    for (final r in _ratings) {
      total += r.bintang;
    }
    return total / _ratings.length;
  }

  /// Total biaya jarak dari order selesai (opsional, info tambahan).
  int get totalBiayaJarak {
    var total = 0;
    for (final o in _completedOrders) {
      total += o.biayaJarak;
    }
    return total;
  }

  // ---------------------------------------------------------------------
  // Load / refresh
  // ---------------------------------------------------------------------

  Future<void> load() async {
    _state = MitraEarningsViewState.loading;
    _errorMessage = null;
    _safeNotify();
    await _fetchAll();
  }

  Future<void> _fetchAll() async {
    try {
      final orders = await _repository.fetchCompletedOrders();
      final ratings = await _repository.fetchRatings();
      final serviceNames = await _repository.fetchServiceNames(
        orders.map((o) => o.serviceId).toSet(),
      );

      final kodeById = <String, String>{};
      for (final o in orders) {
        kodeById[o.id] = o.kodeOrder;
      }

      _completedOrders = orders;
      _ratings = ratings;
      _serviceNames = serviceNames;
      _orderKodeById = kodeById;
      _state = MitraEarningsViewState.data;
      _errorMessage = null;
    } on MitraEarningsException catch (e) {
      _errorMessage = e.message;
      _state = MitraEarningsViewState.error;
    } catch (_) {
      _errorMessage =
          'Gagal memuat data pendapatan. Periksa koneksi Anda.';
      _state = MitraEarningsViewState.error;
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
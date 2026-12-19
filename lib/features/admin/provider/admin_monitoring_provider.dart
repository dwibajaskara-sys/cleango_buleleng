import 'package:flutter/foundation.dart';

import '../../../models/complaint.dart';
import '../../../models/mitra_cancel_log.dart';
import '../../../models/order.dart';
import '../repository/admin_monitoring_repository.dart';

/// Kondisi tampilan Screen 21.
enum AdminMonitoringViewState { loading, error, data }

/// Filter tab Komplain.
enum AdminComplaintFilter { semua, open, diproses, selesai }

/// Filter tab Order (sama dengan OrderStatus + semua).
enum AdminOrderFilter {
  semua,
  menungguMitra,
  diambilMitra,
  menujuLokasi,
  dikerjakan,
  menungguPembayaran,
  selesai,
  dibatalkanPelanggan,
  kedaluwarsa,
  dispute,
}

/// Provider Admin: Monitoring Transaksi & Komplain (Screen 21).
///
/// Alur: Screen -> Provider -> Repository -> Supabase (AGENTS.md §2).
/// Data monitoring diambil sebagai satu bundel; filter di memori.
/// Aksi tanggapi komplain lewat RPC tanggapi_komplain.
class AdminMonitoringProvider extends ChangeNotifier {
  AdminMonitoringProvider({required this._repository});

  final AdminMonitoringRepository _repository;

  AdminMonitoringViewState _state = AdminMonitoringViewState.loading;
  String? _errorMessage;
  List<Order> _orders = const [];
  List<Complaint> _complaints = const [];
  List<MitraCancelLog> _cancelLogs = const [];
  Map<String, String> _orderKodeById = const {};
  Map<String, String> _profileNamaById = const {};
  AdminComplaintFilter _complaintFilter = AdminComplaintFilter.semua;
  AdminOrderFilter _orderFilter = AdminOrderFilter.semua;
  bool _isRefreshing = false;
  String? _processingComplaintId;
  bool _disposed = false;

  // ---- Getters ----
  AdminMonitoringViewState get state => _state;
  String? get errorMessage => _errorMessage;
  List<Order> get allOrders => _orders;
  List<Complaint> get allComplaints => _complaints;
  List<MitraCancelLog> get cancelLogs => _cancelLogs;
  Map<String, String> get orderKodeById => _orderKodeById;
  Map<String, String> get profileNamaById => _profileNamaById;
  AdminComplaintFilter get complaintFilter => _complaintFilter;
  AdminOrderFilter get orderFilter => _orderFilter;
  bool get isRefreshing => _isRefreshing;
  String? get processingComplaintId => _processingComplaintId;

  /// Order terfilter sesuai [orderFilter].
  List<Order> get orders {
    if (_orderFilter == AdminOrderFilter.semua) return _orders;
    final target = _orderFilter.toOrderStatus();
    return _orders.where((o) => o.status == target).toList();
  }

  /// Komplain terfilter sesuai [complaintFilter].
  List<Complaint> get complaints {
    if (_complaintFilter == AdminComplaintFilter.semua) return _complaints;
    final target = switch (_complaintFilter) {
      AdminComplaintFilter.open => ComplaintStatus.open,
      AdminComplaintFilter.diproses => ComplaintStatus.diproses,
      AdminComplaintFilter.selesai => ComplaintStatus.selesai,
      AdminComplaintFilter.semua => null,
    };
    if (target == null) return _complaints;
    return _complaints.where((c) => c.status == target).toList();
  }

  int countComplaintsFor(AdminComplaintFilter f) {
    if (f == AdminComplaintFilter.semua) return _complaints.length;
    final target = switch (f) {
      AdminComplaintFilter.open => ComplaintStatus.open,
      AdminComplaintFilter.diproses => ComplaintStatus.diproses,
      AdminComplaintFilter.selesai => ComplaintStatus.selesai,
      AdminComplaintFilter.semua => null,
    };
    if (target == null) return _complaints.length;
    return _complaints.where((c) => c.status == target).length;
  }

  // ---------------------------------------------------------------------
  // Load / refresh / filter
  // ---------------------------------------------------------------------

  Future<void> load() async {
    _state = AdminMonitoringViewState.loading;
    _errorMessage = null;
    _safeNotify();
    await _fetchBundle();
  }

  Future<void> _fetchBundle() async {
    try {
      final bundle = await _repository.fetchBundle();
      _orders = bundle.orders;
      _complaints = bundle.complaints;
      _cancelLogs = bundle.cancelLogs;
      _orderKodeById = bundle.orderKodeById;
      _profileNamaById = bundle.profileNamaById;
      _state = AdminMonitoringViewState.data;
      _errorMessage = null;
    } on AdminMonitoringException catch (e) {
      _errorMessage = e.message;
      _state = AdminMonitoringViewState.error;
    } catch (_) {
      _errorMessage = 'Gagal memuat data monitoring. Periksa koneksi Anda.';
      _state = AdminMonitoringViewState.error;
    }
    _safeNotify();
  }

  Future<void> refresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    _safeNotify();
    try {
      await _fetchBundle();
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  void setComplaintFilter(AdminComplaintFilter f) {
    if (_complaintFilter == f) return;
    _complaintFilter = f;
    _safeNotify();
  }

  void setOrderFilter(AdminOrderFilter f) {
    if (_orderFilter == f) return;
    _orderFilter = f;
    _safeNotify();
  }

  // ---------------------------------------------------------------------
  // Aksi
  // ---------------------------------------------------------------------

  /// Tanggapi komplain lewat RPC tanggapi_komplain.
  /// [tindakan] dari enum [ComplaintAction]; [tanggapan] wajib.
  Future<bool> tanggapiKomplain({
    required String complaintId,
    required ComplaintAction tindakan,
    required String tanggapan,
  }) async {
    if (_processingComplaintId != null) return false;
    final trimmed = tanggapan.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Tanggapan wajib diisi.';
      _safeNotify();
      return false;
    }
    _processingComplaintId = complaintId;
    _errorMessage = null;
    _safeNotify();
    try {
      await _repository.tanggapiKomplain(
        complaintId: complaintId,
        tindakan: tindakan,
        tanggapan: trimmed,
      );
      await _fetchBundle();
      return true;
    } on AdminMonitoringException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menanggapi komplain. Periksa koneksi Anda.';
      return false;
    } finally {
      _processingComplaintId = null;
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

/// Extension untuk memetakan AdminOrderFilter -> OrderStatus (null untuk
/// semua).
extension AdminOrderFilterX on AdminOrderFilter {
  OrderStatus? toOrderStatus() => switch (this) {
    AdminOrderFilter.semua => null,
    AdminOrderFilter.menungguMitra => OrderStatus.menungguMitra,
    AdminOrderFilter.diambilMitra => OrderStatus.diambilMitra,
    AdminOrderFilter.menujuLokasi => OrderStatus.menujuLokasi,
    AdminOrderFilter.dikerjakan => OrderStatus.dikerjakan,
    AdminOrderFilter.menungguPembayaran => OrderStatus.menungguPembayaran,
    AdminOrderFilter.selesai => OrderStatus.selesai,
    AdminOrderFilter.dibatalkanPelanggan => OrderStatus.dibatalkanPelanggan,
    AdminOrderFilter.kedaluwarsa => OrderStatus.kedaluwarsa,
    AdminOrderFilter.dispute => OrderStatus.dispute,
  };
}
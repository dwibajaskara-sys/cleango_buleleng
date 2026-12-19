import 'package:flutter/foundation.dart';

import '../../../models/order.dart';
import '../../../models/order_addon.dart';
import '../../../models/order_public.dart';
import '../../../models/order_status_history.dart';
import '../../../models/payment.dart';
import '../order/mitra_location_service.dart';
import '../repository/mitra_order_repository.dart';

/// Kondisi tampilan Screen 15.
enum MitraOrderDetailViewState { loading, error, data }

/// Provider Detail Order Mitra (Screen 15).
///
/// Mendukung dua mode:
/// - Mode A (argumen OrderPublic): order belum diambil. Hanya info
///   non-sensitif + tombol "Ambil Order".
/// - Mode B (argumen Order): order sudah milik mitra. Detail lengkap +
///   aksi ubah status / batalkan.
///
/// Alur: Screen -> Provider -> Repository -> Supabase (AGENTS.md §2).
/// GPS diambil lewat MitraLocationService.
class MitraOrderDetailProvider extends ChangeNotifier {
  MitraOrderDetailProvider({
    required this._repository,
    required this._locationService,
  });

  final MitraOrderRepository _repository;
  final MitraLocationService _locationService;

  MitraOrderDetailViewState _state = MitraOrderDetailViewState.loading;
  String? _errorMessage;
  OrderPublic? _orderPublic;
  Order? _order;
  PelangganKontak? _kontak;
  List<OrderAddon> _addons = const [];
  List<OrderStatusHistory> _history = const [];
  Payment? _payment;
  String? _serviceName;
  String? _fotoLokasiSignedUrl;
  String? _fotoSebelumSignedUrl;
  String? _fotoSesudahSignedUrl;
  bool _isTakingOrder = false;
  bool _isUpdatingStatus = false;
  bool _isCancelling = false;
  bool _isRefreshing = false;
  bool _disposed = false;

  // ---- Getters ----
  MitraOrderDetailViewState get state => _state;
  String? get errorMessage => _errorMessage;
  OrderPublic? get orderPublic => _orderPublic;
  Order? get order => _order;
  PelangganKontak? get kontak => _kontak;
  List<OrderAddon> get addons => _addons;
  List<OrderStatusHistory> get history => _history;
  Payment? get payment => _payment;
  String? get serviceName => _serviceName;
  String? get fotoLokasiSignedUrl => _fotoLokasiSignedUrl;
  String? get fotoSebelumSignedUrl => _fotoSebelumSignedUrl;
  String? get fotoSesudahSignedUrl => _fotoSesudahSignedUrl;
  bool get isTakingOrder => _isTakingOrder;
  bool get isUpdatingStatus => _isUpdatingStatus;
  bool get isCancelling => _isCancelling;
  bool get isRefreshing => _isRefreshing;

  /// Apakah sedang mode A (belum diambil).
  bool get isModeAmbil => _orderPublic != null && _order == null;

  /// Apakah sedang mode B (sudah milik mitra).
  bool get isModeKelola => _order != null;

  // ---------------------------------------------------------------------
  // Load
  // ---------------------------------------------------------------------

  /// Mode A: dari OrderPublic (dipanggil Dashboard). Tidak query orders
  /// (mitra belum berhak baca tabel orders sebelum mengambil).
  Future<void> loadFromPublic(OrderPublic orderPublic) async {
    _orderPublic = orderPublic;
    _order = null;
    _errorMessage = null;
    _state = MitraOrderDetailViewState.loading;
    _safeNotify();
    try {
      _serviceName = await _repository.fetchServiceName(orderPublic.serviceId);
      _state = MitraOrderDetailViewState.data;
    } on MitraOrderException catch (e) {
      // Nama layanan gagal tidak perlu memblokir seluruh layar; pakai fallback.
      _serviceName = null;
      _state = MitraOrderDetailViewState.data;
      _errorMessage = e.message;
    } catch (_) {
      _serviceName = null;
      _state = MitraOrderDetailViewState.data;
    }
    _safeNotify();
  }

  /// Mode B: dari Order (sudah diambil). Ambil data segar + kontak + addons
  /// + history + payment + nama layanan + signed URL foto.
  Future<void> loadFromOrder(Order order) async {
    _order = order;
    _orderPublic = null;
    _state = MitraOrderDetailViewState.loading;
    _errorMessage = null;
    _safeNotify();
    await _reloadOrderData(order.id);
  }

  Future<void> _reloadOrderData(String orderId) async {
    try {
      final fresh = await _repository.fetchOrderById(orderId);
      _order = fresh;
      _serviceName = await _repository.fetchServiceName(fresh.serviceId);
      _kontak = await _repository.fetchPelangganKontak(orderId);
      _addons = await _repository.fetchOrderAddons(orderId);
      _history = await _repository.fetchStatusHistory(orderId);
      _payment = await _repository.fetchLatestPayment(orderId);

      _fotoLokasiSignedUrl = await _repository
          .createOrderPhotoSignedUrl(fresh.fotoLokasiUrl);
      _fotoSebelumSignedUrl = await _repository
          .createOrderPhotoSignedUrl(fresh.fotoSebelumUrl);
      _fotoSesudahSignedUrl = await _repository
          .createOrderPhotoSignedUrl(fresh.fotoSesudahUrl);

      _state = MitraOrderDetailViewState.data;
      _errorMessage = null;
    } on MitraOrderException catch (e) {
      _errorMessage = e.message;
      _state = MitraOrderDetailViewState.error;
    } catch (_) {
      _errorMessage = 'Gagal memuat detail order. Periksa koneksi Anda.';
      _state = MitraOrderDetailViewState.error;
    }
    _safeNotify();
  }

  /// Refresh manual (pull-to-refresh / tombol refresh).
  Future<void> refresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    _safeNotify();
    try {
      if (_order != null) {
        await _repository.expireStaleOrders();
        await _reloadOrderData(_order!.id);
      } else if (_orderPublic != null) {
        await _repository.expireStaleOrders();
        // Mode A: tidak ada data segar yang bisa diambil dari orders (belum
        // berhak). Cukup refresh nama layanan.
        _serviceName = await _repository.fetchServiceName(
          _orderPublic!.serviceId,
        );
      }
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  // ---------------------------------------------------------------------
  // Aksi
  // ---------------------------------------------------------------------

  /// Mode A: Ambil Order (atomik). Minta GPS dulu.
  /// Mengembalikan true bila sukses (order menjadi milik mitra -> mode B).
  Future<bool> ambilOrder() async {
    final pub = _orderPublic;
    if (pub == null) return false;
    if (_isTakingOrder) return false;
    _isTakingOrder = true;
    _errorMessage = null;
    _safeNotify();
    try {
      final pos = await _locationService.getCurrentPosition();
      final result = await _repository.ambilOrder(
        orderId: pub.id,
        lat: pos.lat,
        lng: pos.lng,
      );
      if (result == null) {
        _errorMessage = 'Order sudah diambil mitra lain.';
        return false;
      }
      _order = result;
      _orderPublic = null;
      _isTakingOrder = false;
      _safeNotify();
      // Muat data lengkap mode B.
      await _reloadOrderData(result.id);
      return true;
    } on MitraLocationException catch (e) {
      _errorMessage = e.message;
      return false;
    } on MitraOrderException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengambil order. Periksa koneksi Anda.';
      return false;
    } finally {
      _isTakingOrder = false;
      _safeNotify();
    }
  }

  /// Mode B: mulai jalan (butuh GPS snapshot).
  Future<bool> mulaiJalan() async {
    final o = _order;
    if (o == null) return false;
    return _runStatusChange(() async {
      final pos = await _locationService.getCurrentPosition();
      return _repository.ubahStatusOrder(
        orderId: o.id,
        statusBaru: 'menuju_lokasi',
        lat: pos.lat,
        lng: pos.lng,
      );
    });
  }

  /// Mode B: mulai kerja (butuh foto sebelum sudah tersimpan).
  Future<bool> mulaiKerja() async {
    final o = _order;
    if (o == null) return false;
    return _runStatusChange(
      () => _repository.ubahStatusOrder(
        orderId: o.id,
        statusBaru: 'dikerjakan',
      ),
    );
  }

  /// Mode B: tandai selesai -> menunggu_pembayaran (butuh foto sesudah +
  /// persetujuan biaya tidak menunggu).
  Future<bool> tandaiSelesai() async {
    final o = _order;
    if (o == null) return false;
    return _runStatusChange(
      () => _repository.ubahStatusOrder(
        orderId: o.id,
        statusBaru: 'menunggu_pembayaran',
      ),
    );
  }

  /// Mode B: batalkan order (alasan wajib).
  Future<bool> batalkan(String alasan) async {
    final o = _order;
    if (o == null) return false;
    if (_isCancelling) return false;
    _isCancelling = true;
    _errorMessage = null;
    _safeNotify();
    try {
      final updated = await _repository.batalkanOrderMitra(
        orderId: o.id,
        alasan: alasan,
      );
      _order = updated;
      _errorMessage = null;
      return true;
    } on MitraOrderException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal membatalkan order. Periksa koneksi Anda.';
      return false;
    } finally {
      _isCancelling = false;
      _safeNotify();
    }
  }

  Future<bool> _runStatusChange(Future<Order> Function() action) async {
    if (_isUpdatingStatus) return false;
    _isUpdatingStatus = true;
    _errorMessage = null;
    _safeNotify();
    try {
      final updated = await action();
      _order = updated;
      _errorMessage = null;
      _safeNotify();
      await _reloadOrderData(updated.id);
      return true;
    } on MitraLocationException catch (e) {
      _errorMessage = e.message;
      return false;
    } on MitraOrderException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengubah status order. Periksa koneksi Anda.';
      return false;
    } finally {
      _isUpdatingStatus = false;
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
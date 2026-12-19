import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/notif/notification_service.dart';
import '../../../models/mitra_document.dart';
import '../../../models/order_public.dart';
import '../../../models/profile.dart';
import '../repository/mitra_dashboard_repository.dart';

/// Kondisi tampilan Dashboard Mitra.
enum MitraDashboardViewState { loading, error, data }

/// Status verifikasi mitra untuk UI Dashboard.
enum MitraVerificationState { menunggu, ditolak, terverifikasi, ditangguhkan }

/// Provider Dashboard Mitra (Screen 14).
///
/// Alur: Screen -> Provider -> Repository -> Supabase (AGENTS.md §2).
/// Provider menyimpan state + memanggil Repository + polling.
/// Provider TIDAK memanggil Supabase langsung.
class MitraDashboardProvider extends ChangeNotifier {
  MitraDashboardProvider({
    required this._repository,
    required this._notificationService,
    this._pollingInterval = const Duration(seconds: 30),
  });

  final MitraDashboardRepository _repository;
  final NotificationService _notificationService;
  final Duration _pollingInterval;

  MitraDashboardViewState _state = MitraDashboardViewState.loading;
  String? _errorMessage;
  Profile? _profile;
  MitraDocument? _latestDocument;
  List<OrderPublic> _ordersPublic = const [];
  Map<String, String> _serviceNames = const {};
  bool _isTogglingOnline = false;
  bool _isRefreshing = false;
  bool _notificationPermissionAttempted = false;
  bool _notificationPermissionInProgress = false;
  bool _disposed = false;
  Timer? _pollTimer;
  final Set<String> _notifiedOrderIds = <String>{};

  // ---- Getters ----
  MitraDashboardViewState get state => _state;
  String? get errorMessage => _errorMessage;
  Profile? get profile => _profile;
  MitraDocument? get latestDocument => _latestDocument;
  List<OrderPublic> get ordersPublic => _ordersPublic;
  Map<String, String> get serviceNames => _serviceNames;
  bool get isTogglingOnline => _isTogglingOnline;
  bool get isRefreshing => _isRefreshing;

  /// Apakah mitra boleh melihat daftar order: verified, online, tidak suspended.
  bool get canSeeOrders =>
      _profile != null &&
      _profile!.isVerified &&
      _profile!.isOnline &&
      !_profile!.isSuspended;

  /// Status verifikasi untuk UI:
  /// - suspended -> ditangguhkan
  /// - verified -> terverifikasi
  /// - belum verified + dokumen rejected -> ditolak
  /// - selain itu -> menunggu verifikasi
  MitraVerificationState get verificationState {
    final p = _profile;
    if (p == null) return MitraVerificationState.menunggu;
    if (p.isSuspended) return MitraVerificationState.ditangguhkan;
    if (p.isVerified) return MitraVerificationState.terverifikasi;
    if (_latestDocument?.status == MitraDocumentStatus.rejected) {
      return MitraVerificationState.ditolak;
    }
    return MitraVerificationState.menunggu;
  }

  /// Alasan penolakan dari dokumen terbaru (null bila bukan ditolak).
  String? get rejectionReason {
    if (verificationState != MitraVerificationState.ditolak) return null;
    return _latestDocument?.catatanAdmin;
  }

  /// Muat data awal. Dipanggil Screen di initState.
  Future<void> load() async {
    _state = MitraDashboardViewState.loading;
    _errorMessage = null;
    _safeNotify();
    unawaited(_requestNotificationPermissionIfNeeded());

    try {
      final profile = await _repository.fetchOwnProfile();
      final latestDoc = await _repository.fetchLatestDocument();
      _profile = profile;
      _latestDocument = latestDoc;

      if (profile.isVerified && profile.isOnline && !profile.isSuspended) {
        await _repository.expireStaleOrders();
        final orders = await _repository.fetchOrdersPublic();
        _ordersPublic = orders;
        _serviceNames = await _repository.fetchServiceNames(
          orders.map((o) => o.serviceId).toSet(),
        );
        _notifyNewOrders(orders);
      } else {
        _ordersPublic = const [];
        _serviceNames = const {};
      }

      _state = MitraDashboardViewState.data;
    } on MitraDashboardException catch (e) {
      _errorMessage = e.message;
      _state = MitraDashboardViewState.error;
    } catch (_) {
      _errorMessage = 'Gagal memuat dashboard. Periksa koneksi Anda.';
      _state = MitraDashboardViewState.error;
    }
    _safeNotify();
  }

  Future<void> _requestNotificationPermissionIfNeeded() async {
    if (_notificationService.permissionRequested ||
        _notificationPermissionAttempted ||
        _notificationPermissionInProgress) {
      return;
    }
    _notificationPermissionAttempted = true;
    _notificationPermissionInProgress = true;
    try {
      await _notificationService.requestPermission();
    } catch (error, stackTrace) {
      _reportNotificationError(error, stackTrace, 'Meminta izin notifikasi.');
    } finally {
      _notificationPermissionInProgress = false;
    }
  }

  /// Refresh manual (pull-to-refresh / tombol refresh). Tidak menampilkan
  /// loading penuh; cukup flag isRefreshing.
  Future<void> refresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    _safeNotify();

    try {
      final profile = await _repository.fetchOwnProfile();
      final latestDoc = await _repository.fetchLatestDocument();
      _profile = profile;
      _latestDocument = latestDoc;

      if (profile.isVerified && profile.isOnline && !profile.isSuspended) {
        await _repository.expireStaleOrders();
        final orders = await _repository.fetchOrdersPublic();
        _ordersPublic = orders;
        _serviceNames = await _repository.fetchServiceNames(
          orders.map((o) => o.serviceId).toSet(),
        );
        _notifyNewOrders(orders);
      } else {
        _ordersPublic = const [];
        _serviceNames = const {};
      }

      _state = MitraDashboardViewState.data;
      _errorMessage = null;
    } on MitraDashboardException catch (e) {
      if (_profile == null) {
        _errorMessage = e.message;
        _state = MitraDashboardViewState.error;
      } else {
        _errorMessage = e.message;
      }
    } catch (_) {
      if (_profile == null) {
        _errorMessage = 'Gagal memuat dashboard. Periksa koneksi Anda.';
        _state = MitraDashboardViewState.error;
      } else {
        _errorMessage = 'Gagal memperbarui data. Periksa koneksi Anda.';
      }
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  /// Toggle online/offline. Mengembalikan true bila berhasil.
  Future<bool> toggleOnline(bool value) async {
    if (_isTogglingOnline) return false;
    _isTogglingOnline = true;
    _safeNotify();
    try {
      final updated = await _repository.updateOnlineStatus(isOnline: value);
      _profile = updated;
      _errorMessage = null;

      if (updated.isVerified && updated.isOnline && !updated.isSuspended) {
        await _repository.expireStaleOrders();
        final orders = await _repository.fetchOrdersPublic();
        _ordersPublic = orders;
        _serviceNames = await _repository.fetchServiceNames(
          orders.map((o) => o.serviceId).toSet(),
        );
        _notifyNewOrders(orders);
      } else {
        _ordersPublic = const [];
        _serviceNames = const {};
      }
      _state = MitraDashboardViewState.data;
      return true;
    } on MitraDashboardException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengubah status online. Periksa koneksi Anda.';
      return false;
    } finally {
      _isTogglingOnline = false;
      _safeNotify();
    }
  }

  /// Mulai polling. Dipanggil Screen saat mounted (setelah load sukses).
  /// Polling hanya berjalan bila mitra verified+online+tidak suspended.
  void startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollingInterval, (_) => _pollOnce());
  }

  /// Hentikan polling. Dipanggil Screen di dispose.
  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _pollOnce() async {
    if (_disposed) return;
    final p = _profile;
    if (p == null ||
        !p.isVerified ||
        !p.isOnline ||
        p.isSuspended ||
        _isRefreshing) {
      return;
    }
    try {
      await _repository.expireStaleOrders();
      final orders = await _repository.fetchOrdersPublic();
      final newNames = await _repository.fetchServiceNames(
        orders.map((o) => o.serviceId).toSet(),
      );
      if (_disposed) return;
      _ordersPublic = orders;
      _serviceNames = newNames;
      _notifyNewOrders(orders);
      if (_state == MitraDashboardViewState.data) {
        _safeNotify();
      }
    } catch (error, stackTrace) {
      _reportNotificationError(
        error,
        stackTrace,
        'Memuat order baru untuk notifikasi.',
      );
    }
  }

  /// Kirim notifikasi untuk order yang belum pernah dinotifikasi.
  void _notifyNewOrders(List<OrderPublic> orders) {
    for (final order in orders) {
      if (_notifiedOrderIds.contains(order.id)) continue;
      _notifiedOrderIds.add(order.id);
      unawaited(
        _notificationService
            .show(
              AppNotificationPayload(
                type: AppNotificationType.orderMasuk,
                orderId: order.id,
                kodeOrder: order.kodeOrder,
              ),
            )
            .catchError((Object error, StackTrace stackTrace) {
              _notifiedOrderIds.remove(order.id);
              _reportNotificationError(
                error,
                stackTrace,
                'Menampilkan notifikasi order baru.',
              );
            }),
      );
    }
  }

  void _reportNotificationError(
    Object error,
    StackTrace stackTrace,
    String context,
  ) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'Notifikasi CleanGo',
        context: ErrorDescription(context),
      ),
    );
  }

  /// notifyListeners yang aman setelah dispose.
  void _safeNotify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stopPolling();
    super.dispose();
  }
}

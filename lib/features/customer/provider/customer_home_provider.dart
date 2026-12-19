import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/notif/notification_service.dart';
import '../../../models/order.dart';
import '../home/customer_home_data.dart';
import '../repository/customer_home_repository.dart';

enum CustomerHomeState { loading, error, data }

class CustomerHomeProvider extends ChangeNotifier {
  CustomerHomeProvider(
    this._dataSource, {
    Future<bool> Function()? requestNotificationPermission,
    Future<void> Function(AppNotificationPayload payload)? showNotification,
    this.pollingInterval = const Duration(seconds: 30),
  }) : _requestPermission = requestNotificationPermission,
       _showNotificationCallback = showNotification;

  final CustomerHomeDataSource _dataSource;
  final Future<bool> Function()? _requestPermission;
  final Future<void> Function(AppNotificationPayload payload)?
  _showNotificationCallback;
  final Duration pollingInterval;
  CustomerHomeState _state = CustomerHomeState.loading;
  CustomerHomeData? _data;
  Object? _error;
  bool _isRefreshing = false;
  bool _hasNotificationBaseline = false;
  bool _permissionRequested = false;
  bool _disposed = false;
  Timer? _pollTimer;
  final Map<String, Order> _observedOrders = {};

  CustomerHomeState get state => _state;
  CustomerHomeData? get data => _data;
  Object? get error => _error;
  bool get isRefreshing => _isRefreshing;

  Future<void> start() async {
    if (_pollTimer != null || _disposed) return;
    if (_data == null) {
      await load();
    } else {
      await refresh();
    }
    if (_state == CustomerHomeState.data) {
      await _requestNotificationPermission();
    }
    if (!_disposed && _data?.activeOrders.isNotEmpty == true) {
      _pollTimer = Timer.periodic(pollingInterval, (_) {
        unawaited(refresh());
      });
    }
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> load() async {
    _state = CustomerHomeState.loading;
    _error = null;
    _safeNotify();
    try {
      await _fetchHome();
      _state = CustomerHomeState.data;
    } catch (error) {
      _error = error;
      _state = CustomerHomeState.error;
    }
    _safeNotify();
  }

  Future<void> refresh() async {
    if (_isRefreshing || _disposed) return;
    _isRefreshing = true;
    _safeNotify();
    try {
      await _fetchHome();
      _error = null;
      _state = CustomerHomeState.data;
    } catch (error) {
      _error = error;
      if (_data == null) _state = CustomerHomeState.error;
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  Future<void> _fetchHome() async {
    final data = await _dataSource.loadHome();
    final previousIds = _observedOrders.keys.toSet();
    final latestOrders = <String, Order>{};
    if (previousIds.isNotEmpty) {
      try {
        for (final order in await _dataSource.loadTrackedOrders(previousIds)) {
          latestOrders[order.id] = order;
        }
      } catch (error, stackTrace) {
        _reportOptionalNotificationError(
          error,
          stackTrace,
          'Memuat perubahan pesanan untuk notifikasi.',
        );
      }
    }
    for (final order in data.activeOrders) {
      latestOrders[order.id] = order;
    }
    if (data.activeOrders.isEmpty) {
      stopPolling();
    } else if (_pollTimer == null && !_disposed) {
      _pollTimer = Timer.periodic(pollingInterval, (_) {
        unawaited(refresh());
      });
    }

    if (!_hasNotificationBaseline) {
      _observedOrders.addAll(latestOrders);
      _hasNotificationBaseline = true;
    } else {
      for (final order in latestOrders.values) {
        final previous = _observedOrders[order.id];
        if (previous != null) {
          if (previous.status != order.status) {
            _showNotification(AppNotificationType.statusBerubah, order);
          }
          if (previous.persetujuanBiaya != FeeApproval.menunggu &&
              order.persetujuanBiaya == FeeApproval.menunggu) {
            _showNotification(AppNotificationType.persetujuanBiaya, order);
          }
        }
        _observedOrders[order.id] = order;
      }
    }
    _data = data;
  }

  Future<void> _requestNotificationPermission() async {
    final requestPermission = _requestPermission;
    if (_permissionRequested || requestPermission == null) return;
    _permissionRequested = true;
    try {
      await requestPermission();
    } catch (error, stackTrace) {
      _reportOptionalNotificationError(
        error,
        stackTrace,
        'Meminta izin notifikasi.',
      );
    }
  }

  void _showNotification(AppNotificationType type, Order order) {
    final showNotification = _showNotificationCallback;
    if (showNotification == null) return;
    unawaited(
      showNotification(
        AppNotificationPayload(
          type: type,
          orderId: order.id,
          kodeOrder: order.kodeOrder,
        ),
      ).catchError((Object error, StackTrace stackTrace) {
        _reportOptionalNotificationError(
          error,
          stackTrace,
          'Menampilkan notifikasi pesanan.',
        );
      }),
    );
  }

  void _reportOptionalNotificationError(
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

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stopPolling();
    super.dispose();
  }
}

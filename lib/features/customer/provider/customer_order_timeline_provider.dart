import 'dart:async';

import 'package:flutter/foundation.dart';

import '../order/customer_order_timeline_data.dart';

class CustomerOrderTimelineProvider extends ChangeNotifier {
  CustomerOrderTimelineProvider(
    this._dataSource, {
    this.pollingInterval = const Duration(seconds: 30),
  });

  final CustomerOrderTimelineDataSource _dataSource;
  final Duration pollingInterval;
  CustomerOrderTimelineData? _timeline;
  Object? _error;
  String? _orderId;
  bool _isLoading = true;
  bool _isFetching = false;
  bool _isActing = false;
  bool _disposed = false;
  Timer? _pollTimer;

  CustomerOrderTimelineData? get timeline => _timeline;
  Object? get error => _error;
  bool get isLoading => _isLoading;
  bool get isFetching => _isFetching;
  bool get isActing => _isActing;

  void start(String orderId) {
    if (_orderId != orderId) {
      _orderId = orderId;
      _timeline = null;
      _isLoading = true;
    }
    _pollTimer ??= Timer.periodic(pollingInterval, (_) {
        if (!_isFetching && !_isActing) unawaited(load());
      });
    unawaited(load());
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> load() async {
    final orderId = _orderId;
    if (orderId == null || _isFetching || _isActing || _disposed) return;
    _isFetching = true;
    _isLoading = _timeline == null;
    _error = null;
    _safeNotify();
    try {
      _timeline = await _dataSource.loadTimeline(orderId);
    } catch (error) {
      _error = error;
    } finally {
      _isLoading = false;
      _isFetching = false;
      _safeNotify();
    }
  }

  Future<void> cancelOrder() =>
      _runAction((orderId) => _dataSource.cancelOrder(orderId));

  Future<void> decideAdditionalFee({required bool approve}) => _runAction(
    (orderId) => _dataSource.decideAdditionalFee(orderId, approve: approve),
  );

  Future<void> submitComplaint(String content) =>
      _runAction((orderId) => _dataSource.submitComplaint(orderId, content));

  Future<void> _runAction(Future<void> Function(String orderId) action) async {
    final orderId = _orderId;
    if (orderId == null || _isActing) return;
    _isActing = true;
    _safeNotify();
    try {
      await action(orderId);
      await loadAfterAction();
    } finally {
      _isActing = false;
      _safeNotify();
    }
  }

  Future<void> loadAfterAction() async {
    final orderId = _orderId;
    if (orderId == null || _disposed) return;
    _isFetching = true;
    _error = null;
    _safeNotify();
    try {
      _timeline = await _dataSource.loadTimeline(orderId);
    } catch (error) {
      _error = error;
    } finally {
      _isFetching = false;
      _isLoading = false;
      _safeNotify();
    }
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

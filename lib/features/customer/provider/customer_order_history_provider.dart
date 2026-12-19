import 'dart:async';

import 'package:flutter/foundation.dart';

import '../history/customer_order_history_data.dart';

class CustomerOrderHistoryProvider extends ChangeNotifier {
  CustomerOrderHistoryProvider(this._dataSource);

  final CustomerOrderHistoryDataSource _dataSource;
  CustomerOrderHistoryData? _data;
  StreamSubscription<bool>? _connectivitySubscription;
  Object? _error;
  String _selectedStatus = 'all';
  bool _isLoading = true;
  bool _isFetching = false;
  bool _reloadRequested = false;
  bool _disposed = false;

  CustomerOrderHistoryData? get data => _data;
  Object? get error => _error;
  String get selectedStatus => _selectedStatus;
  bool get isLoading => _isLoading;
  bool get isFetching => _isFetching;

  void start() {
    _connectivitySubscription ??= _dataSource.connectivityChanges.listen(
      _onConnectivityChanged,
      onError: (Object error, StackTrace stackTrace) {
        _error = error;
        _safeNotify();
      },
    );
    unawaited(load());
  }

  Future<void> stop() async {
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  void setSelectedStatus(String status) {
    _selectedStatus = status;
    _safeNotify();
  }

  void _onConnectivityChanged(bool isOnline) {
    final data = _data;
    if (data != null && data.isOffline == !isOnline) return;
    if (_isFetching) {
      _reloadRequested = true;
      return;
    }
    unawaited(load());
  }

  Future<void> load() async {
    if (_isFetching || _disposed) return;
    _isFetching = true;
    _isLoading = _data == null;
    _error = null;
    _safeNotify();
    try {
      _data = await _dataSource.loadHistory();
      _error = null;
    } catch (error) {
      _error = error;
    } finally {
      _isFetching = false;
      _isLoading = false;
      _safeNotify();
      if (_reloadRequested && !_disposed) {
        _reloadRequested = false;
        unawaited(load());
      }
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(stop());
    super.dispose();
  }
}

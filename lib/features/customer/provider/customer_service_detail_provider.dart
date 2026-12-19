import 'package:flutter/foundation.dart';

import '../repository/customer_service_detail_repository.dart';
import '../../../models/service_addon.dart';

enum CustomerServiceDetailState { loading, error, data }

class CustomerServiceDetailProvider extends ChangeNotifier {
  CustomerServiceDetailProvider(this._dataSource);

  final CustomerServiceDetailDataSource _dataSource;
  CustomerServiceDetailState _state = CustomerServiceDetailState.loading;
  List<ServiceAddon> _addons = const [];
  Object? _error;
  bool _isRefreshing = false;

  CustomerServiceDetailState get state => _state;
  List<ServiceAddon> get addons => _addons;
  Object? get error => _error;
  bool get isRefreshing => _isRefreshing;

  Future<void> loadAddons() async {
    _state = CustomerServiceDetailState.loading;
    _error = null;
    notifyListeners();
    try {
      _addons = await _dataSource.loadActiveAddons();
      _state = CustomerServiceDetailState.data;
    } catch (error) {
      _error = error;
      _state = CustomerServiceDetailState.error;
    }
    notifyListeners();
  }

  Future<void> refreshAddons() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    notifyListeners();
    try {
      _addons = await _dataSource.loadActiveAddons();
      _error = null;
      _state = CustomerServiceDetailState.data;
    } catch (error) {
      _error = error;
      if (_addons.isEmpty) _state = CustomerServiceDetailState.error;
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }
}

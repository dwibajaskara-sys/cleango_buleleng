import 'package:flutter/foundation.dart';

import '../order/customer_order_form_data.dart';
import '../order/customer_order_summary_data.dart';

enum CustomerOrderSummaryState { loading, error, data }

class CustomerOrderSummaryProvider extends ChangeNotifier {
  CustomerOrderSummaryProvider(this._dataSource);

  final CustomerOrderSummaryDataSource _dataSource;
  CustomerOrderSummaryState _state = CustomerOrderSummaryState.loading;
  CustomerOrderPriceSummary? _summary;
  Object? _error;
  bool _isSubmitting = false;
  bool _disposed = false;

  CustomerOrderSummaryState get state => _state;
  CustomerOrderPriceSummary? get summary => _summary;
  Object? get error => _error;
  bool get isSubmitting => _isSubmitting;

  Future<void> load(OrderFormSubmission submission) async {
    _state = CustomerOrderSummaryState.loading;
    _summary = null;
    _error = null;
    _safeNotify();
    try {
      _summary = await _dataSource.loadPriceSummary(submission);
      _state = CustomerOrderSummaryState.data;
    } catch (error) {
      _error = error;
      _state = CustomerOrderSummaryState.error;
    }
    _safeNotify();
  }

  Future<CustomerOrderSubmissionResult> submit(
    OrderFormSubmission submission,
  ) async {
    if (_isSubmitting) {
      throw StateError('Pesanan sedang dikirim.');
    }
    _isSubmitting = true;
    _error = null;
    _safeNotify();
    try {
      return await _dataSource.submitOrder(submission);
    } catch (error) {
      _error = error;
      rethrow;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

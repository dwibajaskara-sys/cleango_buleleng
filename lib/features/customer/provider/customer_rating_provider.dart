import 'package:flutter/foundation.dart';

import '../../../models/rating.dart';
import '../rating/customer_rating_data.dart';

class CustomerRatingProvider extends ChangeNotifier {
  CustomerRatingProvider(this._dataSource);

  final CustomerRatingDataSource _dataSource;
  CustomerRatingData? _data;
  Object? _loadError;
  Object? _actionError;
  String? _orderId;
  int? _selectedStars;
  bool _isLoading = true;
  bool _isFetching = false;
  bool _isSubmitting = false;
  bool _disposed = false;

  CustomerRatingData? get data => _data;
  Object? get loadError => _loadError;
  Object? get actionError => _actionError;
  int? get selectedStars => _selectedStars;
  bool get isLoading => _isLoading;
  bool get isFetching => _isFetching;
  bool get isSubmitting => _isSubmitting;

  Future<void> load(String orderId) async {
    if (_isFetching || _isSubmitting) return;
    if (_orderId != orderId) {
      _orderId = orderId;
      _data = null;
      _selectedStars = null;
    }
    _isFetching = true;
    _isLoading = _data == null;
    _loadError = null;
    _safeNotify();
    try {
      _data = await _dataSource.loadRating(orderId);
      _loadError = null;
    } catch (error) {
      _loadError = error;
    } finally {
      _isFetching = false;
      _isLoading = false;
      _safeNotify();
    }
  }

  void setSelectedStars(int stars) {
    if (stars < 1 || stars > 5) return;
    _selectedStars = stars;
    _safeNotify();
  }

  Future<Rating> submit(String comment) async {
    final orderId = _orderId;
    final data = _data;
    final stars = _selectedStars;
    if (orderId == null || data == null || _isSubmitting) {
      throw StateError('Rating belum siap dikirim.');
    }
    if (!data.canSubmitRating) {
      throw StateError('Rating tidak tersedia untuk pesanan ini.');
    }
    if (stars == null) {
      throw StateError('Pilih jumlah bintang terlebih dahulu.');
    }

    _isSubmitting = true;
    _actionError = null;
    _safeNotify();
    try {
      final rating = await _dataSource.submitRating(
        orderId,
        stars: stars,
        comment: comment.trim().isEmpty ? null : comment.trim(),
      );
      _data = CustomerRatingData(
        order: data.order,
        rating: rating,
        mitra: data.mitra,
      );
      return rating;
    } catch (error) {
      _actionError = error;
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

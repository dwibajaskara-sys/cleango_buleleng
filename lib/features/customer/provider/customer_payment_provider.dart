// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/payment.dart';
import '../payment/customer_payment_data.dart';
import '../payment/customer_payment_proof_picker.dart';

class CustomerPaymentProvider extends ChangeNotifier {
  CustomerPaymentProvider({
    required CustomerPaymentDataSource dataSource,
    required PaymentConfirmationDataSource confirmationDataSource,
    required CustomerPaymentProofPicker proofPicker,
  }) : _dataSource = dataSource,
       _confirmationDataSource = confirmationDataSource,
       _proofPicker = proofPicker;

  final CustomerPaymentDataSource _dataSource;
  final PaymentConfirmationDataSource _confirmationDataSource;
  final CustomerPaymentProofPicker _proofPicker;
  CustomerPaymentData? _data;
  Object? _loadError;
  Object? _actionError;
  PaymentMethod _method = PaymentMethod.cod;
  String? _proofPath;
  bool _isLoading = true;
  bool _isFetching = false;
  bool _isSubmitting = false;
  bool _isPickingProof = false;
  bool _isConfirming = false;
  Uri? _signedProofUrl;
  bool _isLoadingProofUrl = false;
  bool _disposed = false;

  CustomerPaymentData? get data => _data;
  Object? get loadError => _loadError;
  Object? get actionError => _actionError;
  PaymentMethod get method => _method;
  String? get proofPath => _proofPath;
  bool get isLoading => _isLoading;
  bool get isFetching => _isFetching;
  bool get isSubmitting => _isSubmitting;
  bool get isPickingProof => _isPickingProof;
  bool get isConfirming => _isConfirming;
  Uri? get signedProofUrl => _signedProofUrl;
  bool get isLoadingProofUrl => _isLoadingProofUrl;

  Future<void> load(String orderId) async {
    if (_isFetching || _isSubmitting) return;
    _isFetching = true;
    _isLoading = _data == null || _data?.order.id != orderId;
    if (_isLoading) _data = null;
    _loadError = null;
    _safeNotify();
    try {
      _data = await _dataSource.loadPayment(orderId);
      _loadError = null;
    } catch (error) {
      _loadError = error;
    } finally {
      _isFetching = false;
      _isLoading = false;
      _safeNotify();
    }
  }

  void setMethod(PaymentMethod method) {
    final data = _data;
    if (method == PaymentMethod.transfer && !(data?.canTransfer ?? false)) {
      return;
    }
    _method = method;
    _safeNotify();
  }

  Future<void> selectProof(ImageSource source) async {
    if (_isPickingProof || _isSubmitting) return;
    _isPickingProof = true;
    _actionError = null;
    _safeNotify();
    try {
      final path = await _proofPicker.pickImage(source);
      if (path != null) _proofPath = path;
    } catch (error) {
      _actionError = error;
      rethrow;
    } finally {
      _isPickingProof = false;
      _safeNotify();
    }
  }

  Future<void> submitPayment() async {
    final data = _data;
    if (data == null || _isSubmitting) return;
    _isSubmitting = true;
    _actionError = null;
    _safeNotify();
    try {
      await _dataSource.submitPayment(
        data.order,
        method: _method,
        proofPath: _method == PaymentMethod.transfer ? _proofPath : null,
      );
      _proofPath = null;
      await _reloadAfterAction(data.order.id);
    } catch (error) {
      _actionError = error;
      rethrow;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  /// Confirms/rejects a payment through the shared repository RPC.
  ///
  /// Postgrest errors are rethrown unchanged so callers can display the
  /// Indonesian message returned by the RPC/trigger.
  Future<Payment> confirmPayment({
    required String paymentId,
    required bool accept,
    String? rejectionReason,
  }) async {
    if (_isConfirming) {
      throw StateError('Konfirmasi pembayaran sedang diproses.');
    }
    _isConfirming = true;
    _actionError = null;
    _safeNotify();
    try {
      return await _confirmationDataSource.confirmPayment(
        paymentId: paymentId,
        accept: accept,
        rejectionReason: rejectionReason,
      );
    } catch (error) {
      _actionError = error;
      rethrow;
    } finally {
      _isConfirming = false;
      _safeNotify();
    }
  }

  Future<Uri> createPaymentProofSignedUrl(String storagePath) async {
    if (_isLoadingProofUrl) {
      throw StateError('Bukti pembayaran sedang dimuat.');
    }
    _isLoadingProofUrl = true;
    _actionError = null;
    _safeNotify();
    try {
      final signedUrl = await _confirmationDataSource
          .createPaymentProofSignedUrl(storagePath);
      _signedProofUrl = signedUrl;
      return signedUrl;
    } catch (error) {
      _actionError = error;
      rethrow;
    } finally {
      _isLoadingProofUrl = false;
      _safeNotify();
    }
  }

  void clearSignedProofUrl() {
    _signedProofUrl = null;
    _safeNotify();
  }

  Future<void> _reloadAfterAction(String orderId) async {
    try {
      _data = await _dataSource.loadPayment(orderId);
      _loadError = null;
    } catch (error) {
      _loadError = error;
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

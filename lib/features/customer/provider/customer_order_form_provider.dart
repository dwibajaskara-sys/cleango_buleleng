// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../models/draft_order.dart';
import '../order/customer_order_form_data.dart';
import '../order/order_form_device_services.dart';

class CustomerOrderFormProvider extends ChangeNotifier {
  CustomerOrderFormProvider({
    required this._dataSource,
    required ConnectivityStatusSource connectivitySource,
    required this._locationSource,
    required this._photoSource,
  }) : _connectivitySource = connectivitySource;

  final CustomerOrderFormDataSource _dataSource;
  final ConnectivityStatusSource _connectivitySource;
  final CurrentLocationSource _locationSource;
  final OrderLocationPhotoSource _photoSource;
  CustomerOrderFormInitialData? _initialData;
  StreamSubscription<bool>? _connectivitySubscription;
  Future<void> _draftSaveQueue = Future<void>.value();
  Object? _loadError;
  String? _connectivityError;
  String? _draftError;
  String? _photoError;
  String? _locationError;
  bool? _isOnline;
  bool _isLoading = true;
  bool _isCapturingPhoto = false;
  bool _isGettingLocation = false;
  bool _isSavingDraft = false;
  bool _isSubmitting = false;
  bool _disposed = false;
  String? _loadedServiceId;

  CustomerOrderFormInitialData? get initialData => _initialData;
  Object? get loadError => _loadError;
  String? get connectivityError => _connectivityError;
  String? get draftError => _draftError;
  String? get photoError => _photoError;
  String? get locationError => _locationError;
  bool? get isOnline => _isOnline;
  bool get isLoading => _isLoading;
  bool get isCapturingPhoto => _isCapturingPhoto;
  bool get isGettingLocation => _isGettingLocation;
  bool get isSavingDraft => _isSavingDraft;
  bool get isSubmitting => _isSubmitting;

  Future<void> start(String serviceId) async {
    _connectivitySubscription ??= _connectivitySource.statusChanges.listen(
      _updateConnectivity,
      onError: (Object error, StackTrace stackTrace) {
        _connectivityError = 'Gagal memantau koneksi: $error';
        _isOnline = null;
        _safeNotify();
      },
    );
    await loadInitialData(serviceId);
    await refreshConnectivity();
  }

  Future<void> stop() async {
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  Future<void> loadInitialData(String serviceId) async {
    if (_loadedServiceId != serviceId) {
      _loadedServiceId = serviceId;
      _initialData = null;
    }
    _isLoading = true;
    _loadError = null;
    _safeNotify();
    try {
      _initialData = await _dataSource.loadInitialData(serviceId);
    } catch (error) {
      _loadError = error;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> refreshConnectivity() async {
    try {
      _updateConnectivity(await _connectivitySource.currentStatus());
    } catch (error) {
      _connectivityError = 'Gagal memeriksa koneksi: $error';
      _isOnline = null;
      _safeNotify();
    }
  }

  void _updateConnectivity(bool isOnline) {
    _isOnline = isOnline;
    _connectivityError = null;
    _safeNotify();
  }

  Future<bool> saveDraft(DraftOrder draft) async {
    _isSavingDraft = true;
    _safeNotify();
    final save = _draftSaveQueue.then((_) => _dataSource.saveDraft(draft));
    _draftSaveQueue = save.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    try {
      await save;
      _draftError = null;
      return true;
    } catch (error) {
      _draftError = 'Gagal menyimpan draft: $error';
      return false;
    } finally {
      _isSavingDraft = false;
      _safeNotify();
    }
  }

  Future<String?> capturePhoto() async {
    _isCapturingPhoto = true;
    _photoError = null;
    _safeNotify();
    try {
      return await _photoSource.captureAndSave();
    } catch (error) {
      _photoError = 'Gagal mengambil foto lokasi: $error';
      rethrow;
    } finally {
      _isCapturingPhoto = false;
      _safeNotify();
    }
  }

  Future<bool> photoExists(String path) async {
    try {
      return await _photoSource.exists(path);
    } catch (error) {
      _photoError = 'Gagal memeriksa foto lokasi: $error';
      _safeNotify();
      rethrow;
    }
  }

  Future<({double latitude, double longitude})> currentPosition() async {
    _isGettingLocation = true;
    _locationError = null;
    _safeNotify();
    try {
      return await _locationSource.currentPosition();
    } on LocationAccessException {
      rethrow;
    } catch (error) {
      _locationError = 'Gagal mengambil lokasi: $error';
      rethrow;
    } finally {
      _isGettingLocation = false;
      _safeNotify();
    }
  }

  Future<bool> openLocationSettings(LocationSettingsTarget target) =>
      _locationSource.openSettings(target);

  Future<void> deletePhoto(String path) => _photoSource.delete(path);

  void clearPhotoError() {
    _photoError = null;
    _safeNotify();
  }

  void setPhotoError(String? message) {
    _photoError = message;
    _safeNotify();
  }

  void setLocationError(String? message) {
    _locationError = message;
    _safeNotify();
  }

  void setSubmitting(bool value) {
    _isSubmitting = value;
    _safeNotify();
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

import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../../core/utils/image_upload_file_type.dart';
import 'order_photo_data.dart';

abstract interface class ConnectivityStatusSource {
  Future<bool> currentStatus();

  Stream<bool> get statusChanges;
}

class ConnectivityPlusStatusSource implements ConnectivityStatusSource {
  ConnectivityPlusStatusSource([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> currentStatus() async =>
      _isOnline(await _connectivity.checkConnectivity());

  @override
  Stream<bool> get statusChanges =>
      _connectivity.onConnectivityChanged.map(_isOnline);

  bool _isOnline(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
}

enum LocationSettingsTarget { app, device }

enum LocationFailureReason {
  serviceDisabled,
  permissionDenied,
  permissionPermanentlyDenied,
}

class LocationAccessException implements Exception {
  const LocationAccessException(this.reason);

  final LocationFailureReason reason;
}

abstract interface class CurrentLocationSource {
  Future<({double latitude, double longitude})> currentPosition();

  Future<bool> openSettings(LocationSettingsTarget target);
}

class GeolocatorCurrentLocationSource implements CurrentLocationSource {
  @override
  Future<({double latitude, double longitude})> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationAccessException(
        LocationFailureReason.serviceDisabled,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationAccessException(
        LocationFailureReason.permissionDenied,
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationAccessException(
        LocationFailureReason.permissionPermanentlyDenied,
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return (latitude: position.latitude, longitude: position.longitude);
  }

  @override
  Future<bool> openSettings(LocationSettingsTarget target) => switch (target) {
    LocationSettingsTarget.app => Geolocator.openAppSettings(),
    LocationSettingsTarget.device => Geolocator.openLocationSettings(),
  };
}

abstract interface class OrderLocationPhotoSource {
  Future<String?> captureAndSave();

  Future<bool> exists(String filePath);

  Future<void> delete(String filePath);
}

class CameraOrderLocationPhotoSource implements OrderLocationPhotoSource {
  CameraOrderLocationPhotoSource({
    ImagePicker? imagePicker,
    Future<Directory> Function()? documentsDirectory,
  }) : _imagePicker = imagePicker ?? ImagePicker(),
       _documentsDirectory =
           documentsDirectory ?? getApplicationDocumentsDirectory;

  final ImagePicker _imagePicker;
  final Future<Directory> Function() _documentsDirectory;

  @override
  Future<String?> captureAndSave() async {
    final capturedImage = await _imagePicker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    if (capturedImage == null) {
      return null;
    }

    if (kIsWeb) {
      final bytes = await capturedImage.readAsBytes();
      if (bytes.isEmpty ||
          bytes.lengthInBytes > ImageUploadFileType.maximumSizeBytes) {
        throw StateError('Ukuran foto harus lebih dari 0 dan maksimal 5 MB.');
      }
      final fileType = ImageUploadFileType.fromPath(
        capturedImage.name,
        label: 'foto lokasi',
      );
      return OrderPhotoData.encodeWebPhoto(bytes: bytes, fileType: fileType);
    }

    final directory = Directory(
      path.join((await _documentsDirectory()).path, 'order-photos'),
    );
    await directory.create(recursive: true);

    final extension = path.extension(capturedImage.path);
    final safeExtension = RegExp(r'^\.[a-zA-Z0-9]{1,6}$').hasMatch(extension)
        ? extension
        : '.jpg';
    final savedPath = path.join(
      directory.path,
      '${DateTime.now().microsecondsSinceEpoch}$safeExtension',
    );
    await File(capturedImage.path).copy(savedPath);
    return savedPath;
  }

  @override
  Future<bool> exists(String filePath) async {
    final webPhoto = OrderPhotoData.decodeWebPhoto(filePath);
    if (webPhoto != null) {
      return webPhoto.bytes.lengthInBytes <=
          ImageUploadFileType.maximumSizeBytes;
    }
    if (kIsWeb) return false;
    return File(filePath).exists();
  }

  @override
  Future<void> delete(String filePath) async {
    if (kIsWeb) return;
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }
}

import 'dart:async';
import 'package:geolocator/geolocator.dart';

/// Error lokasi yang siap ditampilkan ke pengguna.
class MitraLocationException implements Exception {
  const MitraLocationException(this.message, {this.needsSettings = false});

  final String message;

  /// true bila pengguna perlu membuka pengaturan lokasi (GPS mati / izin
  /// ditolak permanen).
  final bool needsSettings;

  @override
  String toString() => 'MitraLocationException: $message';
}

/// Posisi GPS sederhana (lat/lng).
typedef MitraLatLng = ({double lat, double lng});

/// Helper GPS untuk aksi mitra yang butuh lokasi (ambil_order, menuju_lokasi).
///
/// Tidak memanggil Supabase. Hanya membungkus geolocator agar Provider bisa
/// menangani error dengan pesan berbahasa Indonesia dan tahu kapan harus
/// menawarkan tombol "Buka Pengaturan Lokasi".
class MitraLocationService {
  const MitraLocationService();

  /// Ambil posisi saat ini. Melempar [MitraLocationException] bila:
  /// - layanan lokasi (GPS) mati -> needsSettings = true
  /// - izin ditolak / ditolak permanen -> needsSettings = true (permanen)
  /// - gagal mendapatkan posisi (timeout / tidak tersedia) -> needsSettings = false
  Future<MitraLatLng> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const MitraLocationException(
        'Layanan lokasi (GPS) tidak aktif. Aktifkan lokasi untuk melanjutkan.',
        needsSettings: true,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const MitraLocationException(
        'Izin lokasi diperlukan untuk melanjutkan.',
        needsSettings: true,
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const MitraLocationException(
        'Izin lokasi ditolak permanen. Buka pengaturan aplikasi untuk '
        'mengizinkan lokasi.',
        needsSettings: true,
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return (lat: position.latitude, lng: position.longitude);
    } on TimeoutException {
      throw const MitraLocationException(
        'Gagal mendapatkan lokasi (timeout). Coba lagi di area terbuka.',
      );
    } catch (_) {
      throw const MitraLocationException(
        'Gagal mendapatkan lokasi. Coba lagi.',
      );
    }
  }

  /// Buka pengaturan lokasi perangkat (untuk tombol "Aktifkan Lokasi").
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  /// Buka pengaturan izin aplikasi (untuk izin ditolak permanen).
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
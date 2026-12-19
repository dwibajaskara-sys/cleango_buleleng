import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Error kamera yang siap ditampilkan ke pengguna.
class MitraPhotoPickerException implements Exception {
  const MitraPhotoPickerException(this.message);

  final String message;

  @override
  String toString() => 'MitraPhotoPickerException: $message';
}

/// Helper kamera untuk Halaman Kerja Mitra (Screen 16).
///
/// Membungkus image_picker agar Provider bisa menangani:
/// - pengguna membatalkan kamera -> return null (bukan error)
/// - kamera tidak tersedia / izin ditolak -> MitraPhotoPickerException
///
/// Tidak memanggil Supabase. Tidak melakukan watermark (itu tugas Provider
/// lewat ImageWatermark).
class MitraWorkPhotoPicker {
  MitraWorkPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Ambil 1 foto dari kamera. Mengembalikan bytes JPEG/PNG/WebP (sesuai
  /// output image_picker), atau null bila pengguna membatalkan.
  ///
  /// [maxWidth] 1600 dan [imageQuality] 85 dipilih agar ukuran file aman di
  /// bawah batas bucket 5 MB setelah watermark JPEG, sambil tetap tajam untuk
  /// watermark.
  Future<Uint8List?> pickFromCamera() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return null;
      return await picked.readAsBytes();
    } on Exception catch (e) {
      throw MitraPhotoPickerException(
        'Gagal membuka kamera: ${e.toString()}',
      );
    } catch (_) {
      throw const MitraPhotoPickerException(
        'Gagal membuka kamera. Coba lagi.',
      );
    }
  }
}
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/profile.dart';
import '../repository/profile_repository.dart';

class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._repository);

  final ProfileDataSource _repository;

  bool loading = true;
  String? error;
  Profile? profile;
  String? avatarUrl;

  Future<bool> loadProfile() async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      final uid = _repository.currentUserId;
      if (uid == null) {
        error = 'Sesi tidak ditemukan. Silakan masuk kembali.';
        return false;
      }
      final loadedProfile = await _repository.getProfile(uid);
      if (loadedProfile == null) {
        error = 'Data profil tidak ditemukan. Silakan coba lagi.';
        return false;
      }
      profile = loadedProfile;
      avatarUrl = _repository.avatarUrl(loadedProfile.fotoProfilUrl);
      return true;
    } on Exception catch (exception) {
      error = _errorMessage(exception);
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String nama,
    required String? noHp,
    required String? alamatDefault,
    String? areaLayanan,
    String? rekeningBank,
    String? rekeningNo,
    String? rekeningNama,
  }) async {
    final currentProfile = profile;
    if (currentProfile == null) {
      error = 'Data profil belum tersedia. Muat ulang profil terlebih dahulu.';
      notifyListeners();
      return false;
    }

    final values = <String, Object?>{
      'nama': nama.trim(),
      'no_hp': _trimOrNull(noHp),
      'alamat_default': _trimOrNull(alamatDefault),
    };
    if (currentProfile.role == ProfileRole.mitra) {
      values.addAll({
        'area_layanan': _trimOrNull(areaLayanan),
        'rekening_bank': _trimOrNull(rekeningBank),
        'rekening_no': _trimOrNull(rekeningNo),
        'rekening_nama': _trimOrNull(rekeningNama),
      });
    }

    loading = true;
    error = null;
    notifyListeners();
    try {
      final updated = await _repository.updateProfile(
        currentProfile.id,
        values,
      );
      profile = updated;
      avatarUrl = _repository.avatarUrl(updated.fotoProfilUrl);
      return true;
    } on Exception catch (exception) {
      error = _errorMessage(exception);
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadAvatar(String filePath) async {
    final currentProfile = profile;
    if (currentProfile == null) {
      error = 'Data profil belum tersedia. Muat ulang profil terlebih dahulu.';
      notifyListeners();
      return false;
    }

    loading = true;
    error = null;
    notifyListeners();
    try {
      final updated = await _repository.uploadAvatar(
        currentProfile.id,
        filePath,
      );
      profile = updated;
      avatarUrl = _repository.avatarUrl(updated.fotoProfilUrl);
      return true;
    } on Exception catch (exception) {
      error = _errorMessage(exception);
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> toggleOnline(bool isOnline) async {
    final currentProfile = profile;
    if (currentProfile == null || currentProfile.role != ProfileRole.mitra) {
      error = 'Fitur online hanya tersedia untuk akun mitra.';
      notifyListeners();
      return false;
    }

    loading = true;
    error = null;
    notifyListeners();
    try {
      profile = await _repository.updateOnline(currentProfile.id, isOnline);
      return true;
    } on Exception catch (exception) {
      error = _errorMessage(exception);
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> logout() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _repository.signOut();
      profile = null;
      avatarUrl = null;
      return true;
    } on Exception catch (exception) {
      error = _errorMessage(exception);
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  static String? _trimOrNull(String? value) {
    final normalized = value?.trim() ?? '';
    return normalized.isEmpty ? null : normalized;
  }

  String _errorMessage(Exception exception) => switch (exception) {
    AuthRetryableFetchException() || SocketException() || TimeoutException() =>
      'Tidak dapat terhubung. Periksa koneksi internet, '
          'lalu coba lagi.',
    PostgrestException(:final message) => message,
    StorageException() =>
      'Foto profil gagal diunggah. Periksa koneksi, '
          'format, dan ukuran berkas.',
    FileSystemException() ||
    FormatException() ||
    StateError() => exception.toString().replaceFirst('Bad state: ', ''),
    _ => 'Perubahan profil gagal. Silakan coba lagi.',
  };
}

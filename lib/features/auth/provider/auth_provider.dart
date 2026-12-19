import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/profile.dart';
import '../repository/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthDataSource _repository;

  bool loading = true;
  String? error;
  Profile? profile;
  bool isAuthenticated = false;
  MitraDocumentInfo? latestMitraDocument;
  String? _pendingMitraUid;

  Future<void> cekSesi() async {
    loading = true;
    error = null;
    profile = null;
    isAuthenticated = false;
    notifyListeners();

    try {
      final session = await _repository.getCurrentSession();
      if (session != null) {
        profile = await _repository.getProfile(session.user.id);
        isAuthenticated = profile != null;
      }
    } on AuthRetryableFetchException {
      error = _sessionCheckError;
    } on SocketException {
      error = _sessionCheckError;
    } on TimeoutException {
      error = _sessionCheckError;
    } on PostgrestException catch (exception) {
      error = _postgrestError(
        exception,
        fallback: 'Profil gagal dimuat. Silakan coba lagi.',
      );
    } on FormatException {
      _clearSession();
    } on StateError {
      error = 'Layanan sesi belum siap. Silakan coba lagi.';
    } catch (_) {
      error = 'Pemeriksaan sesi gagal. Silakan coba lagi.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    loading = true;
    error = null;
    profile = null;
    isAuthenticated = false;
    notifyListeners();

    try {
      final session = await _repository.signInWithPassword(
        email.trim(),
        password,
      );
      if (session == null) {
        error = 'Sesi masuk tidak berhasil dibuat. Silakan coba lagi.';
        return false;
      }

      final signedInProfile = await _repository.getProfile(session.user.id);
      if (signedInProfile == null) {
        error =
            'Profil atau peran akun tidak ditemukan. Silakan hubungi admin.';
        return false;
      }

      profile = signedInProfile;
      isAuthenticated = true;
      return true;
    } on AuthRetryableFetchException {
      error = _connectionError;
      return false;
    } on SocketException {
      error = _connectionError;
      return false;
    } on TimeoutException {
      error = _connectionError;
      return false;
    } on AuthException catch (exception) {
      error = _authErrorMessage(exception);
      return false;
    } on PostgrestException catch (exception) {
      error = _postgrestError(
        exception,
        fallback: 'Gagal memuat profil akun. Silakan coba lagi.',
      );
      return false;
    } on FormatException {
      error = 'Peran akun tidak dikenal. Silakan hubungi admin.';
      return false;
    } on StateError {
      error = 'Layanan masuk belum siap. Silakan coba lagi.';
      return false;
    } catch (_) {
      error = 'Login gagal karena kendala tak terduga. Silakan coba lagi.';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> kirimResetPassword(String email) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      await _repository.resetPassword(email.trim());
      return true;
    } on AuthRetryableFetchException {
      error = _connectionError;
      return false;
    } on AuthException catch (exception) {
      error = exception.statusCode == '429'
          ? 'Terlalu banyak permintaan. Silakan coba beberapa saat lagi.'
          : _passwordResetError;
      return false;
    } on SocketException {
      error = _connectionError;
      return false;
    } on TimeoutException {
      error = _connectionError;
      return false;
    } on Exception {
      error = _passwordResetError;
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> registerPelanggan({
    required String nama,
    required String noHp,
    required String email,
    required String password,
  }) async {
    loading = true;
    error = null;
    profile = null;
    isAuthenticated = false;
    notifyListeners();

    try {
      final session = await _repository.signUpPelanggan(
        nama: nama.trim(),
        noHp: noHp.trim(),
        email: email.trim(),
        password: password,
      );
      if (session == null) {
        error = 'Pendaftaran berhasil, tetapi sesi belum aktif. Silakan masuk.';
        return false;
      }

      final registeredProfile = await _repository.getProfile(session.user.id);
      if (registeredProfile == null) {
        error =
            'Profil belum tersedia. Silakan masuk kembali atau hubungi admin.';
        return false;
      }
      if (registeredProfile.role != ProfileRole.pelanggan) {
        error = 'Peran akun tidak sesuai. Silakan hubungi admin.';
        return false;
      }

      profile = registeredProfile;
      isAuthenticated = true;
      return true;
    } on AuthRetryableFetchException {
      error = _connectionError;
      return false;
    } on AuthException catch (exception) {
      error = _authErrorMessage(exception, isRegistration: true);
      return false;
    } on SocketException {
      error = _connectionError;
      return false;
    } on TimeoutException {
      error = _connectionError;
      return false;
    } on PostgrestException catch (exception) {
      final detail = _postgrestError(
        exception,
        fallback: 'Profil gagal dimuat.',
      );
      error =
          'Akun mungkin sudah dibuat, tetapi profil gagal dimuat: $detail '
          'Coba masuk sebelum mendaftar ulang.';
      return false;
    } on FormatException {
      error = 'Peran akun tidak dikenal. Silakan hubungi admin.';
      return false;
    } on StateError {
      error = 'Layanan pendaftaran belum siap. Silakan coba lagi.';
      return false;
    } catch (_) {
      error =
          'Pendaftaran tidak dapat diselesaikan. Akun mungkin sudah dibuat; '
          'coba masuk sebelum mendaftar ulang.';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> registerMitra({
    required String nama,
    required String noHp,
    required String email,
    required String password,
    required String areaLayanan,
    required String rekeningBank,
    required String rekeningNo,
    required String rekeningNama,
    required String fotoKtpPath,
    required String fotoDiriPath,
    required String keahlian,
  }) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      if (_pendingMitraUid == null) {
        final session = await _repository.signUpMitra(
          nama: nama.trim(),
          noHp: noHp.trim(),
          email: email.trim(),
          password: password,
          areaLayanan: areaLayanan.trim(),
          rekeningBank: rekeningBank.trim(),
          rekeningNo: rekeningNo.trim(),
          rekeningNama: rekeningNama.trim(),
        );
        if (session == null) {
          error =
              'Pendaftaran berhasil, tetapi sesi belum aktif. Silakan masuk.';
          return false;
        }
        _pendingMitraUid = session.user.id;
      }

      final uid = _pendingMitraUid!;
      final registeredProfile = await _repository.getProfile(uid);
      if (registeredProfile == null) {
        error = 'Profil akun belum tersedia. Silakan coba lagi.';
        return false;
      }
      if (registeredProfile.role != ProfileRole.mitra) {
        error = 'Peran akun tidak sesuai. Silakan hubungi admin.';
        return false;
      }

      profile = registeredProfile;
      isAuthenticated = true;
      await _repository.submitMitraDocuments(
        uid: uid,
        fotoKtpPath: fotoKtpPath,
        fotoDiriPath: fotoDiriPath,
        keahlian: keahlian.trim(),
      );
      _pendingMitraUid = null;
      latestMitraDocument = (
        status: 'menunggu',
        catatanAdmin: null,
        keahlian: keahlian.trim(),
      );
      return true;
    } on AuthRetryableFetchException {
      error = _connectionError;
      return false;
    } on AuthException catch (exception) {
      error = _authErrorMessage(exception, isRegistration: true);
      return false;
    } on StorageException {
      error = _documentUploadError;
      return false;
    } on PostgrestException catch (exception) {
      final detail = _postgrestError(
        exception,
        fallback: 'Dokumen atau profil gagal diproses oleh Supabase.',
      );
      error =
          'Akun mitra mungkin sudah dibuat. Detail: $detail '
          'Coba masuk sebelum mendaftar ulang.';
      return false;
    } on SocketException {
      error = _connectionError;
      return false;
    } on TimeoutException {
      error = _connectionError;
      return false;
    } on FileSystemException catch (exception) {
      error = exception.message;
      return false;
    } on FormatException catch (exception) {
      error = exception.message;
      return false;
    } on StateError catch (exception) {
      error = exception.message;
      return false;
    } catch (_) {
      error =
          'Pendaftaran mitra tidak dapat diselesaikan. Akun mungkin sudah '
          'dibuat; coba masuk sebelum mendaftar ulang.';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> loadMitraResubmission() async {
    loading = true;
    error = null;
    latestMitraDocument = null;
    notifyListeners();

    try {
      final session = await _repository.getCurrentSession();
      if (session == null) {
        error = 'Sesi tidak ditemukan. Silakan masuk kembali.';
        return false;
      }
      final currentProfile =
          profile ?? await _repository.getProfile(session.user.id);
      if (currentProfile == null || currentProfile.role != ProfileRole.mitra) {
        error = 'Akun mitra tidak ditemukan. Silakan masuk kembali.';
        return false;
      }
      profile = currentProfile;
      isAuthenticated = true;

      latestMitraDocument = await _repository.getLatestMitraDocument(
        session.user.id,
      );
      if (latestMitraDocument != null &&
          latestMitraDocument!.status != 'rejected') {
        error = 'Dokumen tidak dalam status ditolak atau sudah dikirim.';
        return false;
      }
      return true;
    } on AuthRetryableFetchException {
      error = _connectionError;
      return false;
    } on PostgrestException {
      error = 'Status dokumen gagal dimuat. Periksa koneksi, lalu coba lagi.';
      return false;
    } on SocketException {
      error = _connectionError;
      return false;
    } on TimeoutException {
      error = _connectionError;
      return false;
    } on FormatException catch (exception) {
      error = exception.message;
      return false;
    } on StateError catch (exception) {
      error = exception.message;
      return false;
    } on Exception {
      error = _connectionError;
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> resubmitMitraDocuments({
    required String fotoKtpPath,
    required String fotoDiriPath,
    required String keahlian,
  }) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      final session = await _repository.getCurrentSession();
      if (session == null || profile?.role != ProfileRole.mitra) {
        error = 'Sesi mitra tidak ditemukan. Silakan masuk kembali.';
        return false;
      }

      final latestDocument = await _repository.getLatestMitraDocument(
        session.user.id,
      );
      if (latestDocument != null && latestDocument.status != 'rejected') {
        error = 'Dokumen tidak dalam status ditolak.';
        return false;
      }
      latestMitraDocument = latestDocument;

      await _repository.submitMitraDocuments(
        uid: session.user.id,
        fotoKtpPath: fotoKtpPath,
        fotoDiriPath: fotoDiriPath,
        keahlian: keahlian.trim(),
      );
      latestMitraDocument = (
        status: 'menunggu',
        catatanAdmin: null,
        keahlian: keahlian.trim(),
      );
      return true;
    } on AuthRetryableFetchException {
      error = _connectionError;
      return false;
    } on StorageException {
      error = _documentUploadError;
      return false;
    } on PostgrestException {
      error = 'Dokumen gagal disimpan. Periksa koneksi, lalu coba lagi.';
      return false;
    } on SocketException {
      error = _connectionError;
      return false;
    } on TimeoutException {
      error = _connectionError;
      return false;
    } on FileSystemException catch (exception) {
      error = exception.message;
      return false;
    } on FormatException catch (exception) {
      error = exception.message;
      return false;
    } on StateError catch (exception) {
      error = exception.message;
      return false;
    } on Exception {
      error = _connectionError;
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  static const _sessionCheckError =
      'Tidak dapat memeriksa sesi. Periksa koneksi internet, lalu coba lagi.';
  static const _connectionError =
      'Tidak dapat terhubung. Periksa koneksi internet, lalu coba lagi.';
  static const _documentUploadError =
      'Dokumen gagal diunggah. Periksa koneksi, format, dan ukuran berkas.';
  static const _passwordResetError =
      'Tautan reset belum dapat dikirim. Silakan coba lagi nanti.';

  String _postgrestError(
    PostgrestException exception, {
    required String fallback,
  }) {
    final message = exception.message.trim();
    return message.isEmpty ? fallback : message;
  }

  String _authErrorMessage(
    AuthException exception, {
    bool isRegistration = false,
  }) {
    switch (exception.code) {
      case 'user_already_exists':
      case 'email_exists':
        return 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.';
      case 'weak_password':
        return 'Kata sandi belum memenuhi ketentuan.';
      case 'invalid_credentials':
        return 'Email atau kata sandi salah. Periksa kembali lalu coba lagi.';
      case 'email_not_confirmed':
        return 'Email belum dikonfirmasi. Silakan konfirmasi email Anda.';
      case 'user_banned':
        return 'Akun tidak dapat digunakan. Silakan hubungi admin.';
      case 'over_request_rate_limit':
        return 'Terlalu banyak percobaan. Silakan coba beberapa saat lagi.';
      case 'invalid_jwt':
      case 'session_not_found':
        return 'Sesi tidak valid. Silakan masuk kembali.';
    }
    if (exception.statusCode == '400') {
      if (isRegistration) {
        return 'Data pendaftaran tidak dapat diproses. Periksa kembali isian Anda.';
      }
      return 'Email atau kata sandi salah. Periksa kembali lalu coba lagi.';
    }
    if (exception.statusCode == '429') {
      return 'Terlalu banyak percobaan. Silakan coba beberapa saat lagi.';
    }
    return isRegistration
        ? 'Pendaftaran gagal. Periksa data Anda dan coba lagi.'
        : 'Login gagal. Periksa data Anda dan coba lagi.';
  }

  void _clearSession() {
    error = null;
    profile = null;
    isAuthenticated = false;
  }
}

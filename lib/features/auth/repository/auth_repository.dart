import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/image_upload_file_type.dart';
import '../../../models/profile.dart';

typedef MitraDocumentInfo = ({
  String status,
  String? catatanAdmin,
  String keahlian,
});

abstract interface class AuthDataSource {
  Future<Session?> getCurrentSession();

  Future<Session?> signInWithPassword(String email, String password);

  Future<void> resetPassword(String email);

  Future<Session?> signUpPelanggan({
    required String nama,
    required String noHp,
    required String email,
    required String password,
  });

  Future<Session?> signUpMitra({
    required String nama,
    required String noHp,
    required String email,
    required String password,
    required String areaLayanan,
    required String rekeningBank,
    required String rekeningNo,
    required String rekeningNama,
  });

  Future<MitraDocumentInfo?> getLatestMitraDocument(String uid);

  Future<void> submitMitraDocuments({
    required String uid,
    required String fotoKtpPath,
    required String fotoDiriPath,
    required String keahlian,
  });

  Future<Profile?> getProfile(String uid);
}

class AuthRepository implements AuthDataSource {
  AuthRepository({SupabaseClient Function()? clientProvider})
    : _clientProvider = clientProvider ?? _defaultClientProvider;

  final SupabaseClient Function() _clientProvider;

  SupabaseClient get _client => _clientProvider();

  static SupabaseClient _defaultClientProvider() => AppSupabase.client;

  @override
  Future<Session?> getCurrentSession() async => _client.auth.currentSession;

  @override
  Future<Session?> signInWithPassword(String email, String password) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    return response.session;
  }

  @override
  Future<void> resetPassword(String email) async {
    await _client.auth.resetPasswordForEmail(email);
  }

  @override
  Future<Session?> signUpPelanggan({
    required String nama,
    required String noHp,
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'role': 'pelanggan', 'nama': nama, 'no_hp': noHp},
    );
    return response.session;
  }

  @override
  Future<Session?> signUpMitra({
    required String nama,
    required String noHp,
    required String email,
    required String password,
    required String areaLayanan,
    required String rekeningBank,
    required String rekeningNo,
    required String rekeningNama,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'role': 'mitra',
        'nama': nama,
        'no_hp': noHp,
        'area_layanan': areaLayanan,
        'rekening_bank': rekeningBank,
        'rekening_no': rekeningNo,
        'rekening_nama': rekeningNama,
      },
    );
    return response.session;
  }

  @override
  Future<MitraDocumentInfo?> getLatestMitraDocument(String uid) async {
    _requireCurrentUser(uid);
    final row = await _client
        .from('mitra_documents')
        .select('status, catatan_admin, keahlian')
        .eq('mitra_id', uid)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) {
      return null;
    }

    return (
      status: row['status'] as String,
      catatanAdmin: row['catatan_admin'] as String?,
      keahlian: row['keahlian'] as String? ?? '',
    );
  }

  @override
  Future<void> submitMitraDocuments({
    required String uid,
    required String fotoKtpPath,
    required String fotoDiriPath,
    required String keahlian,
  }) async {
    _requireCurrentUser(uid);
    final latestDocument = await getLatestMitraDocument(uid);
    if (latestDocument?.status == 'menunggu' ||
        latestDocument?.status == 'approved') {
      return;
    }
    if (latestDocument != null && latestDocument.status != 'rejected') {
      throw StateError('Status dokumen tidak memungkinkan pengiriman ulang.');
    }

    await _uploadMitraDocument(
      uid: uid,
      localPath: fotoKtpPath,
      objectPath: '$uid/ktp.jpg',
      label: 'foto KTP',
    );
    await _uploadMitraDocument(
      uid: uid,
      localPath: fotoDiriPath,
      objectPath: '$uid/diri.jpg',
      label: 'foto diri',
    );
    await _client.from('mitra_documents').insert({
      'mitra_id': uid,
      'foto_ktp_url': '$uid/ktp.jpg',
      'foto_diri_url': '$uid/diri.jpg',
      'keahlian': keahlian.trim(),
      'status': 'menunggu',
    });
  }

  Future<void> _uploadMitraDocument({
    required String uid,
    required String localPath,
    required String objectPath,
    required String label,
  }) async {
    final file = File(localPath);
    if (!await file.exists()) {
      throw FileSystemException(
        'Berkas $label tidak ditemukan. Silakan pilih ulang.',
        localPath,
      );
    }
    final size = await file.length();
    if (size == 0 || size > ImageUploadFileType.maximumSizeBytes) {
      throw StateError('Ukuran $label harus lebih dari 0 dan maksimal 5 MB.');
    }

    final fileType = ImageUploadFileType.fromPath(localPath, label: label);
    await _client.storage
        .from('mitra-docs')
        .upload(
          objectPath,
          file,
          fileOptions: FileOptions(
            contentType: fileType.contentType,
            upsert: true,
          ),
        );
  }

  void _requireCurrentUser(String uid) {
    final user = _client.auth.currentUser;
    if (user == null || user.id != uid) {
      throw StateError('Sesi mitra tidak ditemukan. Silakan masuk kembali.');
    }
  }

  @override
  Future<Profile?> getProfile(String uid) async {
    try {
      final row = await _client
          .from('profiles')
          .select(
            'id, role, nama, is_verified, is_online, is_suspended, '
            'rating_rata, created_at',
          )
          .eq('id', uid)
          .maybeSingle();
      if (row == null) {
        return null;
      }

      try {
        return Profile.fromJson(row);
      } on FormatException {
        return null;
      }
    } on AuthException catch (error) {
      if (_isInvalidSession(error)) {
        return null;
      }
      rethrow;
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST301') {
        return null;
      }
      rethrow;
    }
  }

  bool _isInvalidSession(AuthException error) =>
      error is! AuthRetryableFetchException &&
      (error.code == 'invalid_jwt' ||
          error.code == 'session_not_found' ||
          error.statusCode == '401');
}

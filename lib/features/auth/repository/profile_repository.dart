import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/image_upload_file_type.dart';
import '../../../models/profile.dart';

abstract interface class ProfileDataSource {
  String? get currentUserId;

  Future<Profile?> getProfile(String uid);

  Future<Profile> updateProfile(String uid, Map<String, Object?> values);

  Future<Profile> uploadAvatar(String uid, String filePath);

  Future<Profile> updateOnline(String uid, bool isOnline);

  String? avatarUrl(String? path);

  Future<void> signOut();
}

class ProfileRepository implements ProfileDataSource {
  ProfileRepository({SupabaseClient Function()? clientProvider})
    : _clientProvider = clientProvider ?? _defaultClientProvider;

  static const _avatarBucket = 'avatars';
  static const _maximumAvatarBytes = 2 * 1024 * 1024;
  static const _profileColumns =
      'id, role, nama, no_hp, email, alamat_default, foto_profil_url, '
      'is_verified, is_online, is_suspended, area_layanan, rekening_bank, '
      'rekening_no, rekening_nama, rating_rata, created_at';
  static const _editableColumns = {
    'nama',
    'no_hp',
    'alamat_default',
    'area_layanan',
    'rekening_bank',
    'rekening_no',
    'rekening_nama',
    'foto_profil_url',
    'is_online',
  };

  final SupabaseClient Function() _clientProvider;

  SupabaseClient get _client => _clientProvider();

  static SupabaseClient _defaultClientProvider() => AppSupabase.client;

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Future<Profile?> getProfile(String uid) async {
    _requireCurrentUser(uid);
    final row = await _client
        .from('profiles')
        .select(_profileColumns)
        .eq('id', uid)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  @override
  Future<Profile> updateProfile(String uid, Map<String, Object?> values) async {
    _requireCurrentUser(uid);
    if (values.isEmpty ||
        values.keys.any((key) => !_editableColumns.contains(key))) {
      throw ArgumentError('Kolom profil tidak diizinkan untuk diperbarui.');
    }

    final row = await _client
        .from('profiles')
        .update(values)
        .eq('id', uid)
        .select(_profileColumns)
        .maybeSingle();
    if (row == null) {
      throw StateError('Profil tidak ditemukan atau tidak dapat diperbarui.');
    }
    return Profile.fromJson(row);
  }

  @override
  Future<Profile> uploadAvatar(String uid, String filePath) async {
    _requireCurrentUser(uid);
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException(
        'Foto profil tidak ditemukan. Silakan pilih ulang.',
        filePath,
      );
    }
    final fileSize = await file.length();
    if (fileSize == 0 || fileSize > _maximumAvatarBytes) {
      throw StateError(
        'Ukuran foto profil harus lebih dari 0 dan maksimal 2 MB.',
      );
    }

    final fileType = ImageUploadFileType.fromPath(
      filePath,
      label: 'foto profil',
    );
    final objectPath = '$uid/avatar.jpg';
    await _client.storage
        .from(_avatarBucket)
        .upload(
          objectPath,
          file,
          fileOptions: FileOptions(
            contentType: fileType.contentType,
            upsert: true,
          ),
        );
    return updateProfile(uid, {'foto_profil_url': objectPath});
  }

  @override
  Future<Profile> updateOnline(String uid, bool isOnline) =>
      updateProfile(uid, {'is_online': isOnline});

  @override
  String? avatarUrl(String? path) {
    if (path == null || path.isEmpty) {
      return null;
    }
    return _client.storage.from(_avatarBucket).getPublicUrl(path);
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } on Exception {
      if (_client.auth.currentSession == null) {
        return;
      }
      rethrow;
    }
  }

  void _requireCurrentUser(String uid) {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null || currentUser.id != uid) {
      throw StateError('Sesi tidak ditemukan. Silakan masuk kembali.');
    }
  }
}

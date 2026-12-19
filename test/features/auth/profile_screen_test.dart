import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:cleango_buleleng/core/theme/app_theme.dart';
import 'package:cleango_buleleng/features/auth/provider/profile_provider.dart';
import 'package:cleango_buleleng/features/auth/repository/profile_repository.dart';
import 'package:cleango_buleleng/features/auth/screen/profile_avatar_picker.dart';
import 'package:cleango_buleleng/features/auth/screen/profil_screen.dart';
import 'package:cleango_buleleng/models/profile.dart';

class _FakeProfileDataSource implements ProfileDataSource {
  _FakeProfileDataSource({Profile? profile, this.updateFailure})
    : profile = profile ?? _customerProfile;

  Profile? profile;
  final Exception? updateFailure;

  @override
  String? get currentUserId => profile?.id ?? 'profile-id';

  @override
  Future<Profile?> getProfile(String uid) async => profile;

  @override
  Future<Profile> updateProfile(String uid, Map<String, Object?> values) async {
    if (updateFailure case final exception?) {
      throw exception;
    }
    final oldProfile = profile ?? _customerProfile;
    profile = Profile(
      id: oldProfile.id,
      role: oldProfile.role,
      nama: values['nama'] as String? ?? oldProfile.nama,
      noHp: values['no_hp'] as String?,
      email: oldProfile.email,
      alamatDefault: values['alamat_default'] as String?,
      fotoProfilUrl: values['foto_profil_url'] as String?,
      isVerified: oldProfile.isVerified,
      isOnline: values['is_online'] as bool? ?? oldProfile.isOnline,
      isSuspended: oldProfile.isSuspended,
      ratingRata: oldProfile.ratingRata,
      createdAt: oldProfile.createdAt,
    );
    return profile!;
  }

  @override
  Future<Profile> uploadAvatar(String uid, String filePath) async =>
      updateProfile(uid, {'foto_profil_url': '$uid/avatar.jpg'});

  @override
  Future<Profile> updateOnline(String uid, bool isOnline) =>
      updateProfile(uid, {'is_online': isOnline});

  @override
  String? avatarUrl(String? path) => path;

  @override
  Future<void> signOut() async {
    profile = null;
  }
}

class _FakeAvatarPicker implements ProfileAvatarPicker {
  _FakeAvatarPicker(this.file);

  final XFile file;

  @override
  Future<XFile?> pickImage(ImageSource source) async => file;
}

class _OversizedXFile extends XFile {
  _OversizedXFile() : super('avatar.png');

  @override
  Future<int> length() async => 2 * 1024 * 1024 + 1;
}

Profile get _customerProfile => Profile(
  id: 'profile-id',
  role: ProfileRole.pelanggan,
  nama: 'Pengguna',
  noHp: '081234567890',
  email: 'pengguna@example.test',
  isVerified: false,
  isOnline: false,
  isSuspended: false,
  ratingRata: 0,
  createdAt: DateTime.utc(2026),
);

Widget _app(ProfileProvider provider, {ProfileAvatarPicker? avatarPicker}) =>
    ChangeNotifierProvider<ProfileProvider>.value(
      value: provider,
      child: MaterialApp(
        theme: AppTheme.light,
        home: ProfilScreen(avatarPicker: avatarPicker),
      ),
    );

void main() {
  testWidgets('simpan gagal mempertahankan data profil yang sudah dimuat', (
    tester,
  ) async {
    final provider = ProfileProvider(
      _FakeProfileDataSource(updateFailure: const SocketException('offline')),
    );

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Nama Baru');
    await tester.drag(find.byType(ListView), const Offset(0, -800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(provider.profile?.nama, 'Pengguna');
    expect(find.text('Nama Baru'), findsOneWidget);
    expect(
      find.text(
        'Tidak dapat terhubung. Periksa koneksi internet, lalu coba lagi.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('foto profil lebih dari 2 MB ditolak sebelum unggah', (
    tester,
  ) async {
    final source = _FakeProfileDataSource();
    final provider = ProfileProvider(source);

    await tester.pumpWidget(
      _app(provider, avatarPicker: _FakeAvatarPicker(_OversizedXFile())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ganti foto profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ukuran foto profil harus lebih dari 0 dan maksimal 2 MB.'),
      findsOneWidget,
    );
    expect(source.profile?.fotoProfilUrl, isNull);
    expect(tester.takeException(), isNull);
  });
}

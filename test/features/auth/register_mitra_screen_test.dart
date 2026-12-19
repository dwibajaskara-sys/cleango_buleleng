import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:cleango_buleleng/core/routing/app_router.dart';
import 'package:cleango_buleleng/core/theme/app_theme.dart';
import 'package:cleango_buleleng/features/auth/provider/auth_provider.dart';
import 'package:cleango_buleleng/features/auth/repository/auth_repository.dart';
import 'package:cleango_buleleng/features/auth/screen/mitra_document_picker.dart';
import 'package:cleango_buleleng/features/auth/screen/register_mitra_screen.dart';
import 'package:cleango_buleleng/models/profile.dart';

class _FakeAuthDataSource implements AuthDataSource {
  _FakeAuthDataSource({
    this.session,
    this.profile,
    this.documentInfo,
    this.submitFailure,
  });

  final Session? session;
  final Profile? profile;
  MitraDocumentInfo? documentInfo;
  Object? submitFailure;
  int signUpMitraCallCount = 0;
  int submitDocumentCallCount = 0;
  String? submittedUid;
  String? submittedKtpPath;
  String? submittedDiriPath;
  String? submittedSkill;
  String? submittedArea;
  String? submittedBank;
  String? submittedAccount;
  String? submittedAccountName;

  @override
  Future<Session?> getCurrentSession() async => session;

  @override
  Future<Profile?> getProfile(String uid) async => profile;

  @override
  Future<MitraDocumentInfo?> getLatestMitraDocument(String uid) async =>
      documentInfo;

  @override
  Future<Session?> signInWithPassword(String email, String password) async =>
      null;

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<Session?> signUpPelanggan({
    required String nama,
    required String noHp,
    required String email,
    required String password,
  }) async => null;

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
    signUpMitraCallCount++;
    submittedArea = areaLayanan;
    submittedBank = rekeningBank;
    submittedAccount = rekeningNo;
    submittedAccountName = rekeningNama;
    return session;
  }

  @override
  Future<void> submitMitraDocuments({
    required String uid,
    required String fotoKtpPath,
    required String fotoDiriPath,
    required String keahlian,
  }) async {
    final failure = submitFailure;
    if (failure != null) {
      submitFailure = null;
      throw failure;
    }
    submitDocumentCallCount++;
    submittedUid = uid;
    submittedKtpPath = fotoKtpPath;
    submittedDiriPath = fotoDiriPath;
    submittedSkill = keahlian;
  }
}

class _FakeMitraDocumentPicker implements MitraDocumentPicker {
  _FakeMitraDocumentPicker(this.files);

  final List<XFile?> files;

  @override
  Future<XFile?> pickImage(ImageSource source) async => files.removeAt(0);
}

Session _session() => Session(
  accessToken: 'test-token',
  tokenType: 'bearer',
  user: const User(
    id: 'mitra-id',
    appMetadata: {},
    userMetadata: null,
    aud: 'authenticated',
    createdAt: '',
  ),
);

Profile _mitraProfile() => Profile(
  id: 'mitra-id',
  role: ProfileRole.mitra,
  nama: 'Mitra',
  isVerified: false,
  isOnline: false,
  isSuspended: false,
  ratingRata: 0,
  createdAt: DateTime.utc(2026),
);

MitraDocumentInfo _rejectedDocument() => (
  status: 'rejected',
  catatanAdmin: 'Foto KTP kurang jelas.',
  keahlian: 'Bersih rumah',
);

Widget _app(AuthProvider provider, Widget home) =>
    ChangeNotifierProvider<AuthProvider>.value(
      value: provider,
      child: MaterialApp(
        theme: AppTheme.light,
        home: home,
        routes: {
          AppRoutes.mitraDashboard: (_) =>
              const Scaffold(body: Text('Dashboard Mitra')),
          AppRoutes.login: (_) => const Scaffold(body: Text('Halaman Masuk')),
          AppRoutes.profileSettings: (_) =>
              const Scaffold(body: Text('Syarat dan Ketentuan')),
        },
      ),
    );

final _tinyPng = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/lS8AAAAASUVORK5CYII=',
  ),
);

XFile _imageFile(String name) =>
    XFile.fromData(_tinyPng, mimeType: 'image/png', name: name, path: name);

Future<void> _fillRegistrationForm(WidgetTester tester) async {
  const values = [
    'Nama Mitra',
    '081234567890',
    'mitra@example.test',
    'password123',
    'password123',
    'Buleleng',
    'Bank Bali',
    '1234567890',
    'Nama Mitra',
    'Bersih rumah',
  ];
  for (var index = 0; index < values.length; index++) {
    final field = find.byType(TextField).at(index);
    await tester.ensureVisible(field);
    await tester.enterText(field, values[index]);
  }
}

void main() {
  testWidgets('checkbox S&K wajib sebelum pendaftaran mitra', (tester) async {
    final source = _FakeAuthDataSource(
      session: _session(),
      profile: _mitraProfile(),
    );
    final provider = AuthProvider(source)..loading = false;

    await tester.pumpWidget(
      _app(
        provider,
        RegisterMitraScreen(
          documentPicker: _FakeMitraDocumentPicker([
            _imageFile('ktp.png'),
            _imageFile('diri.png'),
          ]),
        ),
      ),
    );
    await _fillRegistrationForm(tester);
    await tester.ensureVisible(find.text('Pilih Foto KTP'));
    await tester.tap(find.text('Pilih Foto KTP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pilih Foto diri'));
    await tester.tap(find.text('Pilih Foto diri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();

    final submitButton = find.widgetWithText(ElevatedButton, 'Daftar');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Persetujuan S&K dan kebijakan privasi wajib dicentang.'),
      findsOneWidget,
    );
    expect(source.signUpMitraCallCount, 0);

    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Mitra'), findsOneWidget);
    expect(source.signUpMitraCallCount, 1);
    expect(source.submittedArea, 'Buleleng');
    expect(source.submittedBank, 'Bank Bali');
    expect(source.submittedAccount, '1234567890');
    expect(source.submittedAccountName, 'Nama Mitra');
    expect(tester.takeException(), isNull);
  });

  testWidgets('dokumen wajib dipilih sebelum kirim ulang', (tester) async {
    final source = _FakeAuthDataSource(
      session: _session(),
      profile: _mitraProfile(),
      documentInfo: _rejectedDocument(),
    );
    final provider = AuthProvider(source)..loading = false;

    await tester.pumpWidget(
      _app(provider, const RegisterMitraScreen(isDocumentResubmission: true)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bersih rumah');
    final submitButton = find.widgetWithText(
      ElevatedButton,
      'Kirim Ulang Dokumen',
    );
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Foto KTP wajib dipilih.'), findsOneWidget);
    expect(find.text('Foto diri wajib dipilih.'), findsOneWidget);
    expect(source.submitDocumentCallCount, 0);
    expect(provider.loading, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('file lebih dari 5 MB ditolak tanpa mengunci tombol', (
    tester,
  ) async {
    final source = _FakeAuthDataSource(
      session: _session(),
      profile: _mitraProfile(),
      documentInfo: _rejectedDocument(),
    );
    final provider = AuthProvider(source)..loading = false;
    await tester.pumpWidget(
      _app(
        provider,
        RegisterMitraScreen(
          isDocumentResubmission: true,
          documentPicker: _FakeMitraDocumentPicker([
            XFile.fromData(
              Uint8List(5 * 1024 * 1024 + 1),
              mimeType: 'image/jpeg',
              name: 'large-ktp.jpg',
              path: 'large-ktp.jpg',
            ),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pilih Foto KTP'));
    await tester.tap(find.text('Pilih Foto KTP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ukuran foto KTP harus lebih dari 0 dan maksimal 5 MB.'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(ElevatedButton, 'Kirim Ulang Dokumen'),
      findsOneWidget,
    );
    expect(provider.loading, isFalse);
    expect(source.submitDocumentCallCount, 0);
  });

  testWidgets('menampilkan alasan penolakan lalu kirim ulang ke Dashboard', (
    tester,
  ) async {
    final source = _FakeAuthDataSource(
      session: _session(),
      profile: _mitraProfile(),
      documentInfo: _rejectedDocument(),
    );
    final provider = AuthProvider(source)..loading = false;

    await tester.pumpWidget(
      _app(
        provider,
        RegisterMitraScreen(
          isDocumentResubmission: true,
          documentPicker: _FakeMitraDocumentPicker([
            _imageFile('ktp.png'),
            _imageFile('diri.png'),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Keterangan penolakan: Foto KTP kurang jelas.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Pilih Foto KTP'));
    await tester.tap(find.text('Pilih Foto KTP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pilih Foto diri'));
    await tester.tap(find.text('Pilih Foto diri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();
    final submitButton = find.widgetWithText(
      ElevatedButton,
      'Kirim Ulang Dokumen',
    );
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Mitra'), findsOneWidget);
    expect(source.submitDocumentCallCount, 1);
    expect(source.submittedKtpPath, 'ktp.png');
    expect(source.submittedDiriPath, 'diri.png');
    expect(tester.takeException(), isNull);
  });

  test('upload offline dapat dicoba ulang tanpa membuat akun kedua', () async {
    final source = _FakeAuthDataSource(
      session: _session(),
      profile: _mitraProfile(),
      submitFailure: const SocketException('offline'),
    );
    final provider = AuthProvider(source)..loading = false;
    const registration = {
      'nama': 'Mitra',
      'noHp': '081234567890',
      'email': 'mitra@example.test',
      'password': 'password123',
      'areaLayanan': 'Buleleng',
      'rekeningBank': 'Bank Bali',
      'rekeningNo': '1234567890',
      'rekeningNama': 'Mitra',
      'fotoKtpPath': 'ktp.png',
      'fotoDiriPath': 'diri.png',
      'keahlian': 'Bersih rumah',
    };

    expect(
      await provider.registerMitra(
        nama: registration['nama']!,
        noHp: registration['noHp']!,
        email: registration['email']!,
        password: registration['password']!,
        areaLayanan: registration['areaLayanan']!,
        rekeningBank: registration['rekeningBank']!,
        rekeningNo: registration['rekeningNo']!,
        rekeningNama: registration['rekeningNama']!,
        fotoKtpPath: registration['fotoKtpPath']!,
        fotoDiriPath: registration['fotoDiriPath']!,
        keahlian: registration['keahlian']!,
      ),
      isFalse,
    );
    expect(provider.error, contains('Periksa koneksi internet'));
    expect(provider.loading, isFalse);

    expect(
      await provider.registerMitra(
        nama: registration['nama']!,
        noHp: registration['noHp']!,
        email: registration['email']!,
        password: registration['password']!,
        areaLayanan: registration['areaLayanan']!,
        rekeningBank: registration['rekeningBank']!,
        rekeningNo: registration['rekeningNo']!,
        rekeningNama: registration['rekeningNama']!,
        fotoKtpPath: registration['fotoKtpPath']!,
        fotoDiriPath: registration['fotoDiriPath']!,
        keahlian: registration['keahlian']!,
      ),
      isTrue,
    );
    expect(source.signUpMitraCallCount, 1);
    expect(source.submitDocumentCallCount, 1);
  });
}

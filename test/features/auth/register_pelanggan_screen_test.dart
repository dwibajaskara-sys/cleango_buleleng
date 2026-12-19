import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:cleango_buleleng/core/routing/app_router.dart';
import 'package:cleango_buleleng/core/theme/app_theme.dart';
import 'package:cleango_buleleng/features/auth/provider/auth_provider.dart';
import 'package:cleango_buleleng/features/auth/repository/auth_repository.dart';
import 'package:cleango_buleleng/features/auth/screen/register_pelanggan_screen.dart';
import 'package:cleango_buleleng/models/profile.dart';

class _FakeAuthDataSource implements AuthDataSource {
  _FakeAuthDataSource({this.session, this.profile, this.signUpError});

  final Session? session;
  final Profile? profile;
  final Exception? signUpError;
  String? submittedNama;
  String? submittedNoHp;
  String? submittedEmail;
  int signUpCallCount = 0;

  @override
  Future<Session?> getCurrentSession() async => null;

  @override
  Future<Profile?> getProfile(String uid) async => profile;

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
  }) async {
    signUpCallCount++;
    submittedNama = nama;
    submittedNoHp = noHp;
    submittedEmail = email;
    if (signUpError case final exception?) {
      throw exception;
    }
    return session;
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
  }) async => session;

  @override
  Future<MitraDocumentInfo?> getLatestMitraDocument(String uid) async => null;

  @override
  Future<void> submitMitraDocuments({
    required String uid,
    required String fotoKtpPath,
    required String fotoDiriPath,
    required String keahlian,
  }) async {}
}

Session _session() => Session(
  accessToken: 'test-token',
  tokenType: 'bearer',
  user: const User(
    id: 'user-id',
    appMetadata: {},
    userMetadata: null,
    aud: 'authenticated',
    createdAt: '',
  ),
);

Profile _customerProfile() => Profile(
  id: 'user-id',
  role: ProfileRole.pelanggan,
  nama: 'Pengguna',
  isVerified: true,
  isOnline: false,
  isSuspended: false,
  ratingRata: 0,
  createdAt: DateTime.utc(2026),
);

Widget _app(AuthProvider provider) =>
    ChangeNotifierProvider<AuthProvider>.value(
      value: provider,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const RegisterPelangganScreen(),
        routes: {
          AppRoutes.customerHome: (_) =>
              const Scaffold(body: Text('Beranda Pelanggan')),
          AppRoutes.profileSettings: (_) =>
              const Scaffold(body: Text('Syarat dan Kebijakan Privasi')),
          AppRoutes.login: (_) => const Scaffold(body: Text('Halaman Masuk')),
        },
      ),
    );

Future<void> _fillForm(
  WidgetTester tester, {
  String phone = '081234567890',
  String email = 'pengguna@example.test',
  String password = 'kata-sandi-aman',
  String confirmation = 'kata-sandi-aman',
}) async {
  await tester.enterText(find.byType(TextField).at(0), 'Nama Pelanggan');
  await tester.enterText(find.byType(TextField).at(1), phone);
  await tester.enterText(find.byType(TextField).at(2), email);
  await tester.enterText(find.byType(TextField).at(3), password);
  await tester.enterText(find.byType(TextField).at(4), confirmation);
}

Future<void> _acceptTerms(WidgetTester tester) async {
  await tester.ensureVisible(find.byType(CheckboxListTile));
  await tester.tap(find.byType(CheckboxListTile));
  await tester.pump();
}

void main() {
  testWidgets('checkbox S&K wajib sebelum mengirim pendaftaran', (
    tester,
  ) async {
    final source = _FakeAuthDataSource();
    final provider = AuthProvider(source)..loading = false;

    await tester.pumpWidget(_app(provider));
    await _fillForm(tester);
    await tester.ensureVisible(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(source.signUpCallCount, 0);
    expect(
      find.text('Persetujuan S&K dan kebijakan privasi wajib dicentang.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('konfirmasi kata sandi yang berbeda ditolak sebelum signUp', (
    tester,
  ) async {
    final source = _FakeAuthDataSource();
    final provider = AuthProvider(source)..loading = false;

    await tester.pumpWidget(_app(provider));
    await _fillForm(tester, confirmation: 'kata-sandi-lain');
    await _acceptTerms(tester);
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(source.signUpCallCount, 0);
    expect(find.text('Konfirmasi kata sandi tidak sama.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('email terdaftar menampilkan pesan dan tombol tetap aktif', (
    tester,
  ) async {
    final source = _FakeAuthDataSource(
      signUpError: const AuthApiException(
        'User already registered',
        statusCode: '400',
        code: 'user_already_exists',
      ),
    );
    final provider = AuthProvider(source)..loading = false;

    await tester.pumpWidget(_app(provider));
    await _fillForm(tester, phone: '+62 812-3456-7890');
    await _acceptTerms(tester);
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Email sudah terdaftar. Silakan masuk atau gunakan email lain.',
      ),
      findsOneWidget,
    );
    expect(source.submittedNoHp, '081234567890');
    final registerButton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Daftar'),
    );
    expect(registerButton.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pendaftaran berhasil mengarahkan ke Home Pelanggan', (
    tester,
  ) async {
    final source = _FakeAuthDataSource(
      session: _session(),
      profile: _customerProfile(),
    );
    final provider = AuthProvider(source)..loading = false;

    await tester.pumpWidget(_app(provider));
    await _fillForm(tester);
    await _acceptTerms(tester);
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(provider.isAuthenticated, isTrue);
    expect(source.submittedNama, 'Nama Pelanggan');
    expect(source.submittedEmail, 'pengguna@example.test');
    expect(source.submittedNoHp, '081234567890');
    expect(find.text('Beranda Pelanggan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tautan S&K dan Masuk membuka route yang benar', (tester) async {
    final provider = AuthProvider(_FakeAuthDataSource())..loading = false;
    await tester.pumpWidget(_app(provider));

    await tester.ensureVisible(find.text('Baca S&K dan Kebijakan Privasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baca S&K dan Kebijakan Privasi'));
    await tester.pumpAndSettle();
    expect(find.text('Syarat dan Kebijakan Privasi'), findsOneWidget);

    Navigator.of(tester.element(find.text('Syarat dan Kebijakan Privasi')))
        .pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sudah punya akun? Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman Masuk'), findsOneWidget);
  });
}

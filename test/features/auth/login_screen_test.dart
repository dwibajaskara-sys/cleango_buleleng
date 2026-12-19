import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:cleango_buleleng/core/routing/app_router.dart';
import 'package:cleango_buleleng/core/theme/app_theme.dart';
import 'package:cleango_buleleng/features/auth/provider/auth_provider.dart';
import 'package:cleango_buleleng/features/auth/repository/auth_repository.dart';
import 'package:cleango_buleleng/features/auth/screen/demo_accounts.dart';
import 'package:cleango_buleleng/features/auth/screen/login_screen.dart';
import 'package:cleango_buleleng/models/profile.dart';

class _FakeAuthDataSource implements AuthDataSource {
  _FakeAuthDataSource({this.session, this.profile, this.signInError});

  final Session? session;
  final Profile? profile;
  final Exception? signInError;
  String? submittedEmail;

  @override
  Future<Session?> getCurrentSession() async => null;

  @override
  Future<Profile?> getProfile(String uid) async => profile;

  @override
  Future<Session?> signInWithPassword(String email, String password) async {
    submittedEmail = email;
    if (signInError case final exception?) {
      throw exception;
    }
    return session;
  }

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<Session?> signUpPelanggan({
    required String nama,
    required String noHp,
    required String email,
    required String password,
  }) async => session;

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
        home: const LoginScreen(),
        routes: {
          AppRoutes.customerHome: (_) =>
              const Scaffold(body: Text('Beranda Pelanggan')),
          AppRoutes.forgotPassword: (_) =>
              const Scaffold(body: Text('Halaman Lupa Password')),
          AppRoutes.registerCustomer: (_) =>
              const Scaffold(body: Text('Daftar Pelanggan')),
          AppRoutes.registerMitra: (_) =>
              const Scaffold(body: Text('Daftar Mitra')),
        },
      ),
    );

Future<void> _enterCredentials(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextField).at(0),
    ' pengguna@example.test ',
  );
  await tester.enterText(find.byType(TextField).at(1), 'kata-sandi-salah');
}

void main() {
  testWidgets('kredensial salah menampilkan pesan dan tombol kembali aktif', (
    tester,
  ) async {
    final source = _FakeAuthDataSource(
      signInError: const AuthApiException(
        'Invalid login credentials',
        statusCode: '400',
        code: 'invalid_credentials',
      ),
    );
    final provider = AuthProvider(source)..loading = false;

    await tester.pumpWidget(_app(provider));
    await _enterCredentials(tester);
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(source.submittedEmail, 'pengguna@example.test');
    expect(
      find.text('Email atau kata sandi salah. Periksa kembali lalu coba lagi.'),
      findsOneWidget,
    );
    final loginButton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Masuk'),
    );
    expect(loginButton.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kegagalan koneksi menampilkan pesan offline yang jelas', (
    tester,
  ) async {
    final provider = AuthProvider(
      _FakeAuthDataSource(
        signInError: AuthRetryableFetchException(message: 'offline'),
      ),
    )..loading = false;

    await tester.pumpWidget(_app(provider));
    await _enterCredentials(tester);
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Tidak dapat terhubung. Periksa koneksi internet, lalu coba lagi.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('login berhasil mengarahkan pelanggan ke beranda', (
    tester,
  ) async {
    final provider = AuthProvider(
      _FakeAuthDataSource(session: _session(), profile: _customerProfile()),
    )..loading = false;

    await tester.pumpWidget(_app(provider));
    await _enterCredentials(tester);
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(provider.isAuthenticated, isTrue);
    expect(find.text('Beranda Pelanggan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tautan lupa password dan pendaftaran membuka screen sesuai', (
    tester,
  ) async {
    final provider = AuthProvider(_FakeAuthDataSource())..loading = false;
    await tester.pumpWidget(_app(provider));

    await tester.tap(find.text('Lupa Password?'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman Lupa Password'), findsOneWidget);

    Navigator.of(tester.element(find.text('Halaman Lupa Password'))).pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Daftar sebagai Pelanggan'));
    await tester.tap(find.text('Daftar sebagai Pelanggan'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Pelanggan'), findsOneWidget);

    Navigator.of(tester.element(find.text('Daftar Pelanggan'))).pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Daftar sebagai Mitra'));
    await tester.tap(find.text('Daftar sebagai Mitra'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Mitra'), findsOneWidget);
  });

  testWidgets('akun demo hanya muncul di debug dan dapat mengisi form', (
    tester,
  ) async {
    final provider = AuthProvider(_FakeAuthDataSource())..loading = false;
    await tester.pumpWidget(_app(provider));

    expect(find.text('Akun Demo'), findsOneWidget);
    await tester.tap(find.text('Akun Demo'));
    await tester.pumpAndSettle();

    expect(find.text('Mitra terverifikasi'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    await tester.ensureVisible(find.text('Isi otomatis').first);
    await tester.tap(find.text('Isi otomatis').first);
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byType(TextField).at(0)).controller?.text,
      DemoAccounts.pelanggan.email,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller?.text,
      DemoAccounts.pelanggan.password,
    );
    expect(tester.takeException(), isNull);
  });
}

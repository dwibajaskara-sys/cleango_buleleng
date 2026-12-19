import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:cleango_buleleng/core/routing/app_router.dart';
import 'package:cleango_buleleng/core/theme/app_theme.dart';
import 'package:cleango_buleleng/features/auth/provider/auth_provider.dart';
import 'package:cleango_buleleng/features/auth/repository/auth_repository.dart';
import 'package:cleango_buleleng/features/auth/screen/lupa_password_screen.dart';
import 'package:cleango_buleleng/models/profile.dart';

class _FakeAuthDataSource implements AuthDataSource {
  Object? resetError;
  String? submittedEmail;
  int resetCallCount = 0;

  @override
  Future<Session?> getCurrentSession() async => null;

  @override
  Future<Profile?> getProfile(String uid) async => null;

  @override
  Future<MitraDocumentInfo?> getLatestMitraDocument(String uid) async => null;

  @override
  Future<Session?> signInWithPassword(String email, String password) async =>
      null;

  @override
  Future<void> resetPassword(String email) async {
    resetCallCount++;
    submittedEmail = email;
    final failure = resetError;
    if (failure != null) {
      resetError = null;
      throw failure;
    }
  }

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
  }) async => null;

  @override
  Future<void> submitMitraDocuments({
    required String uid,
    required String fotoKtpPath,
    required String fotoDiriPath,
    required String keahlian,
  }) async {}
}

Widget _app(AuthProvider provider) =>
    ChangeNotifierProvider<AuthProvider>.value(
      value: provider,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const LupaPasswordScreen(),
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text('Halaman Login')),
        },
      ),
    );

void main() {
  testWidgets('email tidak valid ditolak sebelum permintaan reset', (
    tester,
  ) async {
    final source = _FakeAuthDataSource();
    final provider = AuthProvider(source)..loading = false;

    await tester.pumpWidget(_app(provider));
    await tester.enterText(find.byType(TextField), 'email-tidak-valid');
    await tester.tap(find.text('Kirim Tautan Reset'));
    await tester.pumpAndSettle();

    expect(find.text('Masukkan email yang valid.'), findsOneWidget);
    expect(source.resetCallCount, 0);
    expect(provider.loading, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline tampilkan error, tombol aktif, dan bisa dicoba lagi', (
    tester,
  ) async {
    final source = _FakeAuthDataSource()
      ..resetError = AuthRetryableFetchException(message: 'offline');
    final provider = AuthProvider(source)..loading = false;

    await tester.pumpWidget(_app(provider));
    await tester.enterText(find.byType(TextField), ' pengguna@example.test ');
    await tester.tap(find.text('Kirim Tautan Reset'));
    await tester.pumpAndSettle();

    expect(source.submittedEmail, 'pengguna@example.test');
    expect(
      find.text(
        'Tidak dapat terhubung. Periksa koneksi internet, lalu coba lagi.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Kirim Tautan Reset'),
      ).onPressed,
      isNotNull,
    );
    expect(provider.loading, isFalse);

    await tester.tap(find.text('Kirim Tautan Reset'));
    await tester.pumpAndSettle();

    expect(source.resetCallCount, 2);
    expect(
      find.text(
        'Jika email terdaftar, tautan reset kata sandi akan dikirim.',
      ),
      findsOneWidget,
    );
    expect(find.text('pengguna@example.test'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tautan kembali membuka Login', (tester) async {
    final provider = AuthProvider(_FakeAuthDataSource())..loading = false;

    await tester.pumpWidget(_app(provider));
    await tester.tap(find.text('Kembali ke Login'));
    await tester.pumpAndSettle();

    expect(find.text('Halaman Login'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

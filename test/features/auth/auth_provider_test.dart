import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:cleango_buleleng/core/routing/app_router.dart';
import 'package:cleango_buleleng/features/auth/provider/auth_provider.dart';
import 'package:cleango_buleleng/features/auth/repository/auth_repository.dart';
import 'package:cleango_buleleng/features/auth/screen/splash_screen.dart';
import 'package:cleango_buleleng/models/profile.dart';

class _FakeAuthDataSource implements AuthDataSource {
  _FakeAuthDataSource({
    this.session,
    this.profile,
    this.failure,
    this.profileFailure,
  });

  final Session? session;
  final Profile? profile;
  final Object? failure;
  final Object? profileFailure;
  String? requestedUid;

  @override
  Future<Session?> getCurrentSession() async {
    if (failure case final exception?) {
      throw exception;
    }
    return session;
  }

  @override
  Future<Session?> signInWithPassword(String email, String password) async {
    if (failure case final exception?) {
      throw exception;
    }
    return session;
  }

  @override
  Future<void> resetPassword(String email) async {
    if (failure case final exception?) {
      throw exception;
    }
  }

  @override
  Future<Session?> signUpPelanggan({
    required String nama,
    required String noHp,
    required String email,
    required String password,
  }) async {
    if (failure case final exception?) {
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
  }) async {
    if (failure case final exception?) {
      throw exception;
    }
    return session;
  }

  @override
  Future<MitraDocumentInfo?> getLatestMitraDocument(String uid) async => null;

  @override
  Future<void> submitMitraDocuments({
    required String uid,
    required String fotoKtpPath,
    required String fotoDiriPath,
    required String keahlian,
  }) async {
    if (failure case final exception?) {
      throw exception;
    }
  }

  @override
  Future<Profile?> getProfile(String uid) async {
    requestedUid = uid;
    if (profileFailure case final exception?) {
      throw exception;
    }
    if (failure case final exception?) {
      throw exception;
    }
    return profile;
  }
}

Session _session() => Session(
  accessToken: 'invalid-test-token',
  tokenType: 'bearer',
  user: const User(
    id: 'user-id',
    appMetadata: {},
    userMetadata: null,
    aud: 'authenticated',
    createdAt: '',
  ),
);

Profile _profile(ProfileRole role) => Profile(
  id: 'user-id',
  role: role,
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
        initialRoute: AppRoutes.splash,
        routes: {
          AppRoutes.splash: (_) => const SplashScreen(),
          AppRoutes.login: (_) => const Scaffold(body: Text('Tujuan Login')),
          AppRoutes.customerHome: (_) =>
              const Scaffold(body: Text('Beranda Pelanggan')),
          AppRoutes.mitraDashboard: (_) =>
              const Scaffold(body: Text('Dashboard Mitra')),
          AppRoutes.adminVerifyMitra: (_) =>
              const Scaffold(body: Text('Verifikasi Mitra')),
        },
      ),
    );

void main() {
  testWidgets('tanpa sesi diarahkan ke Login', (tester) async {
    final source = _FakeAuthDataSource();

    await tester.pumpWidget(_app(AuthProvider(source)));
    await tester.pumpAndSettle();

    expect(find.text('Tujuan Login'), findsOneWidget);
    expect(source.requestedUid, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profil hilang dari sesi invalid diarahkan ke Login', (
    tester,
  ) async {
    final source = _FakeAuthDataSource(session: _session());

    await tester.pumpWidget(_app(AuthProvider(source)));
    await tester.pumpAndSettle();

    expect(source.requestedUid, 'user-id');
    expect(find.text('Tujuan Login'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profil terautentikasi diarahkan sesuai role', (tester) async {
    final provider = AuthProvider(
      _FakeAuthDataSource(
        session: _session(),
        profile: _profile(ProfileRole.pelanggan),
      ),
    );

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    expect(provider.isAuthenticated, isTrue);
    expect(find.text('Beranda Pelanggan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kegagalan cek sesi menampilkan error dan tombol coba lagi', (
    tester,
  ) async {
    final source = _FakeAuthDataSource(
      failure: const SocketException('offline'),
    );

    await tester.pumpWidget(_app(AuthProvider(source)));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Tidak dapat memeriksa sesi. Periksa koneksi internet, lalu coba lagi.',
      ),
      findsOneWidget,
    );
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.text('Tujuan Login'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('session check preserves Supabase profile query errors', () async {
    final provider = AuthProvider(
      _FakeAuthDataSource(
        session: _session(),
        profileFailure: PostgrestException(
          message: 'Akses profil ditolak oleh kebijakan database.',
        ),
      ),
    );

    await provider.cekSesi();

    expect(provider.error, 'Akses profil ditolak oleh kebijakan database.');
    expect(provider.error, isNot(contains('koneksi internet')));
  });

  test(
    'login preserves Supabase profile query errors instead of claiming offline',
    () async {
      final provider = AuthProvider(
        _FakeAuthDataSource(
          session: _session(),
          profileFailure: PostgrestException(
            message: 'Akses profil ditolak oleh kebijakan database.',
          ),
        ),
      );

      final signedIn = await provider.login('user@example.test', 'password');

      expect(signedIn, isFalse);
      expect(provider.error, 'Akses profil ditolak oleh kebijakan database.');
      expect(provider.error, isNot(contains('koneksi internet')));
    },
  );

  test(
    'registration says the account may exist when profile query fails',
    () async {
      final provider = AuthProvider(
        _FakeAuthDataSource(
          session: _session(),
          profileFailure: PostgrestException(
            message: 'Profil tidak dapat dibaca.',
          ),
        ),
      );

      final registered = await provider.registerPelanggan(
        nama: 'Pengguna',
        noHp: '081234567890',
        email: 'user@example.test',
        password: 'password',
      );

      expect(registered, isFalse);
      expect(
        provider.error,
        'Akun mungkin sudah dibuat, tetapi profil gagal dimuat: '
        'Profil tidak dapat dibaca. Coba masuk sebelum mendaftar ulang.',
      );
      expect(provider.error, isNot(contains('koneksi internet')));
    },
  );
}

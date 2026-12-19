import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/core/routing/app_router.dart';
import 'package:cleango_buleleng/models/profile.dart';

Profile _profile(
  ProfileRole role, {
  bool isVerified = true,
  bool isSuspended = false,
}) => Profile(
  id: 'profile-id',
  role: role,
  nama: 'Pengguna',
  isVerified: isVerified,
  isOnline: false,
  isSuspended: isSuspended,
  ratingRata: 0,
  createdAt: DateTime.utc(2026),
);

void main() {
  group('AppRouter', () {
    test('registers routes for all 22 screens and document resubmission', () {
      expect(AppRouter.routes, hasLength(23));
      expect(AppRouter.routes.keys, contains(AppRoutes.splash));
      expect(AppRouter.routes.keys, contains(AppRoutes.profileSettings));
      expect(AppRouter.routes.keys, contains(AppRoutes.adminMonitoring));
      expect(AppRouter.routes.keys, contains(AppRoutes.registerMitra));
      expect(AppRouter.routes.keys, contains(AppRoutes.mitraResubmitDocuments));
      expect(AppRouter.routes.keys, contains(AppRoutes.forgotPassword));
    });

    test('routes a missing profile to Login', () {
      expect(AppRouter.homeRouteForProfile(null), AppRoutes.login);
    });

    test('routes each profile role to its landing screen', () {
      expect(
        AppRouter.homeRouteForProfile(_profile(ProfileRole.pelanggan)),
        AppRoutes.customerHome,
      );
      expect(
        AppRouter.homeRouteForProfile(_profile(ProfileRole.mitra)),
        AppRoutes.mitraDashboard,
      );
      expect(
        AppRouter.homeRouteForProfile(
          _profile(ProfileRole.mitra, isVerified: false),
        ),
        AppRoutes.mitraDashboard,
      );
      expect(
        AppRouter.homeRouteForProfile(
          _profile(ProfileRole.mitra, isSuspended: true),
        ),
        AppRoutes.mitraDashboard,
      );
      expect(
        AppRouter.homeRouteForProfile(_profile(ProfileRole.admin)),
        AppRoutes.adminVerifyMitra,
      );
    });

    testWidgets('uses the login placeholder for an unknown route', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          onUnknownRoute: AppRouter.onUnknownRoute,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed('/route-tidak-dikenal'),
                child: const Text('Buka route tidak dikenal'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka route tidak dikenal'));
      await tester.pumpAndSettle();

      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Halaman yang diminta tidak tersedia.'), findsOneWidget);
    });
  });
}

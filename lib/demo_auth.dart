import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/supabase_client.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/provider/auth_provider.dart';
import 'features/auth/provider/profile_provider.dart';
import 'features/auth/repository/auth_repository.dart';
import 'features/auth/repository/profile_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSupabase.initialize();
  runApp(const AuthDemoApp());
}

class AuthDemoApp extends StatelessWidget {
  const AuthDemoApp({super.key});

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(AuthRepository()),
      ),
      ChangeNotifierProvider<ProfileProvider>(
        create: (_) => ProfileProvider(ProfileRepository()),
      ),
    ],
    child: MaterialApp(
      title: 'Demo CleanGo T05–T10',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthDemoLauncher(),
      routes: AppRouter.routes,
      onUnknownRoute: AppRouter.onUnknownRoute,
    ),
  );
}

class AuthDemoLauncher extends StatelessWidget {
  const AuthDemoLauncher({super.key});

  static const _routes = [
    (label: 'T05 — Splash + Cek Sesi', route: AppRoutes.splash),
    (label: 'T06 — Login', route: AppRoutes.login),
    (label: 'T07 — Register Pelanggan', route: AppRoutes.registerCustomer),
    (label: 'T08 — Register Mitra', route: AppRoutes.registerMitra),
    (
      label: 'T08 — Kirim Ulang Dokumen Mitra',
      route: AppRoutes.mitraResubmitDocuments,
    ),
    (label: 'T09 — Lupa Password', route: AppRoutes.forgotPassword),
    (label: 'T10 — Profil & Pengaturan', route: AppRoutes.profileSettings),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Demo Auth & Profil T05–T10')),
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        Text(
          'Demo ini memakai Supabase yang dikonfigurasi untuk aplikasi. '
          'Perubahan yang disimpan akan memengaruhi data akun.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final item in _routes) ...[
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pushNamed(item.route),
              child: Text(item.label, textAlign: TextAlign.center),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    ),
  );
}

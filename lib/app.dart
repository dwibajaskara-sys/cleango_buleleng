import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_typography.dart';
import 'features/auth/provider/auth_provider.dart';
import 'features/auth/provider/profile_provider.dart';
import 'features/auth/repository/auth_repository.dart';
import 'features/auth/repository/profile_repository.dart';

class CleanGoApp extends StatelessWidget {
  const CleanGoApp({super.key, this.showSupabaseConfigWarning = false});

  final bool showSupabaseConfigWarning;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // --- Universal (Kara) ---
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(AuthRepository()),
        ),
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => ProfileProvider(ProfileRepository()),
        ),
        // --- Pelanggan (Syaeful) ---
        // --- Mitra & Admin (Rona) ---
      ],
      child: MaterialApp(
        title: 'CleanGo Buleleng',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        builder: (_, child) {
          final app = child ?? const SizedBox.shrink();
          if (!showSupabaseConfigWarning) {
            return app;
          }

          return Column(
            children: [
              Material(
                color: AppColors.error,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.background,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Supabase belum dikonfigurasi. Tambahkan '
                            'SUPABASE_URL dan SUPABASE_ANON_KEY melalui '
                            '--dart-define untuk mengaktifkan layanan online.',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.background,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: app,
                ),
              ),
            ],
          );
        },
        initialRoute: AppRoutes.splash,
        routes: AppRouter.routes,
        onUnknownRoute: AppRouter.onUnknownRoute,
      ),
    );
  }
}

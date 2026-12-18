import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';

class CleanGoApp extends StatelessWidget {
  const CleanGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // --- Universal (Kara) ---
        Provider<bool>.value(value: true), // Placeholder K1.
        // --- Pelanggan (Syaeful) ---
        // --- Mitra & Admin (Rona) ---
      ],
      child: MaterialApp(
        title: 'CleanGo Buleleng',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.splash,
        routes: AppRouter.routes,
        onUnknownRoute: AppRouter.onUnknownRoute,
      ),
    );
  }
}

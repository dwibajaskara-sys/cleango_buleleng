import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../provider/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _redirectScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<AuthProvider>().cekSesi());
      }
    });
  }

  void _redirect(AuthProvider authProvider) {
    if (authProvider.loading ||
        authProvider.error != null ||
        _redirectScheduled) {
      return;
    }

    _redirectScheduled = true;
    final destination = AppRouter.homeRouteForProfile(
      authProvider.isAuthenticated ? authProvider.profile : null,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed<void, void>(destination);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Consumer<AuthProvider>(
    builder: (context, authProvider, _) {
      _redirect(authProvider);
      final Widget state;
      if (authProvider.loading) {
        state = const LoadingState(message: 'Memeriksa sesi...');
      } else if (authProvider.error case final message?) {
        state = ErrorState(
          message: message,
          onRetry: () => unawaited(authProvider.cekSesi()),
        );
      } else {
        state = const LoadingState(message: 'Mengarahkan...');
      }

      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/logo/CleanGo Logo.png',
                    width: AppSpacing.xl * 2.5,
                    height: AppSpacing.xl * 2.5,
                    fit: BoxFit.contain,
                    semanticLabel: 'Logo CleanGo',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'CleanGo Buleleng',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  state,
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

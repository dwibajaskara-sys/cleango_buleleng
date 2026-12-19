import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import 'demo_accounts.dart';
import '../provider/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final isAuthenticated = await authProvider.login(
      _emailController.text,
      _passwordController.text,
    );
    if (!mounted) {
      return;
    }

    if (!isAuthenticated) {
      final message = authProvider.error;
      if (message != null) {
        AppSnackBar.showError(context, message);
      }
      return;
    }

    final destination = AppRouter.homeRouteForProfile(authProvider.profile);
    Navigator.of(context).pushReplacementNamed<void, void>(destination);
  }

  void _openRoute(String route) {
    Navigator.of(context).pushNamed<void>(route);
  }

  void _fillDemoAccount(DemoAccount account) {
    setState(() {
      _emailController.text = account.email;
      _passwordController.text = account.password;
    });
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Masuk untuk melanjutkan',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppTextField(
                      label: 'Email',
                      controller: _emailController,
                      validator: Validators.email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      label: 'Kata sandi',
                      controller: _passwordController,
                      validator: Validators.requiredField,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: 'Masuk',
                      fullWidth: true,
                      isLoading: authProvider.loading,
                      onPressed: authProvider.loading ? null : _submit,
                    ),
                    if (kDebugMode) ...[
                      const SizedBox(height: AppSpacing.md),
                      Card(
                        child: ExpansionTile(
                          title: const Text('Akun Demo'),
                          subtitle: const Text('Hanya tampil saat debug'),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            0,
                            AppSpacing.lg,
                            AppSpacing.lg,
                          ),
                          children: [
                            for (final account in DemoAccounts.all) ...[
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  account.role,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text('Email: ${account.email}'),
                              ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text('Kata sandi: ${account.password}'),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              AppButton(
                                label: 'Isi otomatis',
                                variant: AppButtonVariant.secondary,
                                fullWidth: true,
                                onPressed: () => _fillDemoAccount(account),
                              ),
                              if (account != DemoAccounts.all.last)
                                const Divider(height: AppSpacing.xl),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Lupa Password?',
                      variant: AppButtonVariant.text,
                      fullWidth: true,
                      onPressed: () => _openRoute(AppRoutes.forgotPassword),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Belum punya akun?',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    AppButton(
                      label: 'Daftar sebagai Pelanggan',
                      variant: AppButtonVariant.text,
                      fullWidth: true,
                      onPressed: () => _openRoute(AppRoutes.registerCustomer),
                    ),
                    AppButton(
                      label: 'Daftar sebagai Mitra',
                      variant: AppButtonVariant.text,
                      fullWidth: true,
                      onPressed: () => _openRoute(AppRoutes.registerMitra),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

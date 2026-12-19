import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../provider/auth_provider.dart';

class LupaPasswordScreen extends StatefulWidget {
  const LupaPasswordScreen({super.key});

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final provider = context.read<AuthProvider>();
    final sent = await provider.kirimResetPassword(_emailController.text);
    if (!mounted) {
      return;
    }

    if (!sent) {
      final message = provider.error;
      if (message != null) {
        AppSnackBar.showError(context, message);
      }
      return;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    AppSnackBar.showSuccess(
      context,
      'Jika email terdaftar, tautan reset kata sandi akan dikirim.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Password')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Masukkan email akun Anda. Jika email terdaftar, kami akan '
                    'mengirimkan tautan untuk mengatur ulang kata sandi.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppTextField(
                    label: 'Email',
                    controller: _emailController,
                    validator: Validators.email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: 'Kirim Tautan Reset',
                    fullWidth: true,
                    isLoading: provider.loading,
                    onPressed: provider.loading ? null : _submit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Kembali ke Login',
                    variant: AppButtonVariant.text,
                    fullWidth: true,
                    onPressed: provider.loading
                        ? null
                        : () => Navigator.of(
                            context,
                          ).pushReplacementNamed<void, void>(AppRoutes.login),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../provider/auth_provider.dart';

class RegisterPelangganScreen extends StatefulWidget {
  const RegisterPelangganScreen({super.key});

  @override
  State<RegisterPelangganScreen> createState() =>
      _RegisterPelangganScreenState();
}

class _RegisterPelangganScreenState extends State<RegisterPelangganScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _noHpController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();

  bool _acceptedTerms = false;
  String? _termsError;

  @override
  void dispose() {
    _namaController.dispose();
    _noHpController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  String? _validatePhone(String? value) {
    final requiredError = Validators.requiredField(value);
    if (requiredError != null) {
      return 'Nomor HP wajib diisi.';
    }

    if (!RegExp(r'^08\d{8,11}$').hasMatch(_normalizePhone(value!))) {
      return 'Masukkan nomor HP Indonesia yang diawali 08 atau +62.';
    }
    return null;
  }

  String _normalizePhone(String value) {
    final compact = value.trim().replaceAll(RegExp(r'[\s()-]'), '');
    return compact.startsWith('+62') ? '0${compact.substring(3)}' : compact;
  }

  String? _validatePassword(String? value) {
    final requiredError = Validators.requiredField(value);
    if (requiredError != null) {
      return requiredError;
    }
    if (value!.length < 8) {
      return 'Kata sandi harus terdiri dari minimal 8 karakter.';
    }
    return null;
  }

  String? _validateConfirmation(String? value) {
    final requiredError = Validators.requiredField(value);
    if (requiredError != null) {
      return requiredError;
    }
    if (value != _passwordController.text) {
      return 'Konfirmasi kata sandi tidak sama.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (!_acceptedTerms) {
      setState(() {
        _termsError = 'Persetujuan S&K dan kebijakan privasi wajib dicentang.';
      });
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final registered = await authProvider.registerPelanggan(
      nama: _namaController.text,
      noHp: _normalizePhone(_noHpController.text),
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) {
      return;
    }

    if (!registered) {
      final message = authProvider.error;
      if (message != null) {
        AppSnackBar.showError(context, message);
      }
      return;
    }

    AppSnackBar.showSuccess(context, 'Pendaftaran berhasil. Selamat datang!');
    Navigator.of(context)
        .pushReplacementNamed<void, void>(AppRoutes.customerHome);
  }

  void _openRoute(String route) {
    Navigator.of(context).pushNamed<void>(route);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Pelanggan')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Nama lengkap',
                  controller: _namaController,
                  validator: Validators.requiredField,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Nomor HP',
                  controller: _noHpController,
                  validator: _validatePhone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.lg),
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
                  validator: _validatePassword,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Konfirmasi kata sandi',
                  controller: _confirmationController,
                  validator: _validateConfirmation,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.lg),
                CheckboxListTile(
                  value: _acceptedTerms,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'Saya menyetujui Syarat & Ketentuan dan Kebijakan Privasi.',
                  ),
                  onChanged: authProvider.loading
                      ? null
                      : (value) {
                          setState(() {
                            _acceptedTerms = value ?? false;
                            if (_acceptedTerms) {
                              _termsError = null;
                            }
                          });
                        },
                ),
                if (_termsError case final message?) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.lg),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Theme.of(context).colorScheme.error,
                          size: AppSpacing.lg,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            message,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                AppButton(
                  label: 'Baca S&K dan Kebijakan Privasi',
                  variant: AppButtonVariant.text,
                  fullWidth: true,
                  onPressed: () => _openRoute(AppRoutes.profileSettings),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Daftar',
                  fullWidth: true,
                  isLoading: authProvider.loading,
                  onPressed: authProvider.loading ? null : _submit,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Sudah punya akun? Masuk',
                  variant: AppButtonVariant.text,
                  fullWidth: true,
                  onPressed: () => _openRoute(AppRoutes.login),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

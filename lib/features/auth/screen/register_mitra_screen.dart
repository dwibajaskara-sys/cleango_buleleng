import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/image_upload_file_type.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../models/profile.dart';
import '../provider/auth_provider.dart';
import 'mitra_document_picker.dart';

class RegisterMitraScreen extends StatefulWidget {
  const RegisterMitraScreen({
    super.key,
    this.documentPicker,
    this.isDocumentResubmission = false,
  });

  final MitraDocumentPicker? documentPicker;
  final bool isDocumentResubmission;

  @override
  State<RegisterMitraScreen> createState() => _RegisterMitraScreenState();
}

class _RegisterMitraScreenState extends State<RegisterMitraScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _noHpController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  final _areaController = TextEditingController();
  final _rekeningBankController = TextEditingController();
  final _rekeningNoController = TextEditingController();
  final _rekeningNamaController = TextEditingController();
  final _keahlianController = TextEditingController();

  late final MitraDocumentPicker _documentPicker;
  XFile? _fotoKtp;
  XFile? _fotoDiri;
  Uint8List? _fotoKtpBytes;
  Uint8List? _fotoDiriBytes;
  String? _fotoKtpError;
  String? _fotoDiriError;
  String? _termsError;
  String? _resubmissionLoadError;
  bool _acceptedTerms = false;
  bool _submitting = false;
  bool _loadingResubmission = false;
  bool _resubmissionLoaded = false;

  @override
  void initState() {
    super.initState();
    _documentPicker = widget.documentPicker ?? ImagePickerMitraDocumentPicker();
    if (widget.isDocumentResubmission) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadResubmissionStatus();
      });
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _noHpController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    _areaController.dispose();
    _rekeningBankController.dispose();
    _rekeningNoController.dispose();
    _rekeningNamaController.dispose();
    _keahlianController.dispose();
    super.dispose();
  }

  Future<void> _loadResubmissionStatus() async {
    setState(() {
      _loadingResubmission = true;
      _resubmissionLoadError = null;
    });

    final provider = context.read<AuthProvider>();
    final loaded = await provider.loadMitraResubmission();
    if (!mounted) {
      return;
    }

    setState(() {
      _loadingResubmission = false;
      _resubmissionLoaded = loaded;
      _resubmissionLoadError = loaded ? null : provider.error;
      if (loaded) {
        _keahlianController.text = provider.latestMitraDocument?.keahlian ?? '';
      }
    });
  }

  String? _validatePhone(String? value) {
    if (Validators.requiredField(value) != null) {
      return 'Nomor HP wajib diisi.';
    }
    final compact = value!.trim().replaceAll(RegExp(r'[\s()-]'), '');
    final normalized = compact.startsWith('+62')
        ? '0${compact.substring(3)}'
        : compact;
    if (!RegExp(r'^08\d{8,11}$').hasMatch(normalized)) {
      return 'Masukkan nomor HP Indonesia yang diawali 08 atau +62.';
    }
    return null;
  }

  String _normalizePhone(String value) {
    final compact = value.trim().replaceAll(RegExp(r'[\s()-]'), '');
    return compact.startsWith('+62') ? '0${compact.substring(3)}' : compact;
  }

  String? _validatePassword(String? value) {
    if (Validators.requiredField(value) != null) {
      return 'Kata sandi wajib diisi.';
    }
    if (value!.length < 8) {
      return 'Kata sandi harus terdiri dari minimal 8 karakter.';
    }
    return null;
  }

  String? _validateConfirmation(String? value) {
    if (Validators.requiredField(value) != null) {
      return 'Konfirmasi kata sandi wajib diisi.';
    }
    if (value != _passwordController.text) {
      return 'Konfirmasi kata sandi tidak sama.';
    }
    return null;
  }

  Future<void> _chooseDocument({required bool isKtp}) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Ambil dengan kamera'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pilih dari galeri'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) {
      return;
    }

    final XFile? pickedFile;
    try {
      pickedFile = await _documentPicker.pickImage(source);
    } on PlatformException {
      if (mounted) {
        AppSnackBar.showError(
          context,
          'Foto tidak dapat diakses. Periksa izin kamera atau galeri.',
        );
      }
      return;
    }
    if (pickedFile == null) {
      return;
    }

    final label = isKtp ? 'foto KTP' : 'foto diri';
    try {
      ImageUploadFileType.fromPath(
        pickedFile.name.isEmpty ? pickedFile.path : pickedFile.name,
        label: label,
      );
      final size = await pickedFile.length();
      if (size == 0 || size > ImageUploadFileType.maximumSizeBytes) {
        _setDocumentError(
          isKtp: isKtp,
          message: 'Ukuran $label harus lebih dari 0 dan maksimal 5 MB.',
        );
        return;
      }
      final bytes = await pickedFile.readAsBytes();
      if (!mounted) {
        return;
      }
      setState(() {
        if (isKtp) {
          _fotoKtp = pickedFile;
          _fotoKtpBytes = bytes;
          _fotoKtpError = null;
        } else {
          _fotoDiri = pickedFile;
          _fotoDiriBytes = bytes;
          _fotoDiriError = null;
        }
      });
    } on FormatException catch (exception) {
      _setDocumentError(isKtp: isKtp, message: exception.message);
    } on FileSystemException {
      _setDocumentError(
        isKtp: isKtp,
        message: 'Berkas $label tidak dapat dibaca. Silakan pilih ulang.',
      );
    }
  }

  void _setDocumentError({required bool isKtp, required String message}) {
    if (!mounted) {
      return;
    }
    setState(() {
      if (isKtp) {
        _fotoKtpError = message;
      } else {
        _fotoDiriError = message;
      }
    });
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) {
      return;
    }

    final accountCreated =
        context.read<AuthProvider>().profile?.role == ProfileRole.mitra;
    setState(() {
      _termsError = null;
      _fotoKtpError = _fotoKtp == null ? 'Foto KTP wajib dipilih.' : null;
      _fotoDiriError = _fotoDiri == null ? 'Foto diri wajib dipilih.' : null;
    });
    if ((!widget.isDocumentResubmission &&
            !accountCreated &&
            !_acceptedTerms) ||
        _fotoKtp == null ||
        _fotoDiri == null) {
      if (!widget.isDocumentResubmission &&
          !accountCreated &&
          !_acceptedTerms) {
        setState(() {
          _termsError =
              'Persetujuan S&K dan kebijakan privasi wajib dicentang.';
        });
      }
      return;
    }

    setState(() => _submitting = true);
    final provider = context.read<AuthProvider>();
    final success = widget.isDocumentResubmission
        ? await provider.resubmitMitraDocuments(
            fotoKtpPath: _fotoKtp!.path,
            fotoDiriPath: _fotoDiri!.path,
            keahlian: _keahlianController.text,
          )
        : await provider.registerMitra(
            nama: _namaController.text,
            noHp: _normalizePhone(_noHpController.text),
            email: _emailController.text,
            password: _passwordController.text,
            areaLayanan: _areaController.text,
            rekeningBank: _rekeningBankController.text,
            rekeningNo: _rekeningNoController.text,
            rekeningNama: _rekeningNamaController.text,
            fotoKtpPath: _fotoKtp!.path,
            fotoDiriPath: _fotoDiri!.path,
            keahlian: _keahlianController.text,
          );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);

    if (!success) {
      final message = provider.error;
      if (message != null) {
        AppSnackBar.showError(context, message);
      }
      return;
    }

    AppSnackBar.showSuccess(
      context,
      widget.isDocumentResubmission
          ? 'Dokumen berhasil dikirim ulang untuk verifikasi.'
          : 'Pendaftaran berhasil. Dokumen menunggu verifikasi.',
    );
    Navigator.of(context)
        .pushReplacementNamed<void, void>(AppRoutes.mitraDashboard);
  }

  void _openRoute(String route) {
    Navigator.of(context).pushNamed<void>(route);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final accountCreated = provider.profile?.role == ProfileRole.mitra;
    if (widget.isDocumentResubmission && _loadingResubmission) {
      return const Scaffold(
        appBar: _RegisterMitraAppBar(isDocumentResubmission: true),
        body: LoadingState(message: 'Memeriksa status dokumen...'),
      );
    }
    final resubmissionLoadError = _resubmissionLoadError;
    if (widget.isDocumentResubmission && resubmissionLoadError != null) {
      return Scaffold(
        appBar: const _RegisterMitraAppBar(isDocumentResubmission: true),
        body: ErrorState(
          message: resubmissionLoadError,
          onRetry: _loadResubmissionStatus,
        ),
      );
    }
    if (widget.isDocumentResubmission && !_resubmissionLoaded) {
      return Scaffold(
        appBar: const _RegisterMitraAppBar(isDocumentResubmission: true),
        body: ErrorState(
          message: 'Status dokumen belum dapat dimuat.',
          onRetry: _loadResubmissionStatus,
        ),
      );
    }

    return Scaffold(
      appBar: _RegisterMitraAppBar(
        isDocumentResubmission: widget.isDocumentResubmission,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.isDocumentResubmission) ...[
                  _rejectionNote(provider),
                ] else ...[
                  AppTextField(
                    label: 'Nama lengkap',
                    controller: _namaController,
                    validator: Validators.requiredField,
                    textInputAction: TextInputAction.next,
                    enabled: !_submitting && !accountCreated,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Nomor HP',
                    controller: _noHpController,
                    validator: _validatePhone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    enabled: !_submitting && !accountCreated,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Email',
                    controller: _emailController,
                    validator: Validators.email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    enabled: !_submitting && !accountCreated,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Kata sandi',
                    controller: _passwordController,
                    validator: _validatePassword,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    enabled: !_submitting && !accountCreated,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Konfirmasi kata sandi',
                    controller: _confirmationController,
                    validator: _validateConfirmation,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    enabled: !_submitting && !accountCreated,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Area layanan (kecamatan)',
                    hintText: 'Contoh: Buleleng',
                    controller: _areaController,
                    validator: Validators.requiredField,
                    textInputAction: TextInputAction.next,
                    enabled: !_submitting && !accountCreated,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Nama bank',
                    controller: _rekeningBankController,
                    validator: Validators.requiredField,
                    textInputAction: TextInputAction.next,
                    enabled: !_submitting && !accountCreated,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Nomor rekening',
                    controller: _rekeningNoController,
                    validator: Validators.requiredField,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    enabled: !_submitting && !accountCreated,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Nama pemilik rekening',
                    controller: _rekeningNamaController,
                    validator: Validators.requiredField,
                    textInputAction: TextInputAction.next,
                    enabled: !_submitting && !accountCreated,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Keahlian',
                  hintText: 'Contoh: bersih kost, rumah, dan sofa',
                  controller: _keahlianController,
                  validator: Validators.requiredField,
                  maxLines: 3,
                  textInputAction: TextInputAction.newline,
                ),
                const SizedBox(height: AppSpacing.lg),
                _documentCard(
                  label: 'Foto KTP',
                  selectedFile: _fotoKtp,
                  previewBytes: _fotoKtpBytes,
                  error: _fotoKtpError,
                  onPressed: () => _chooseDocument(isKtp: true),
                ),
                const SizedBox(height: AppSpacing.lg),
                _documentCard(
                  label: 'Foto diri',
                  selectedFile: _fotoDiri,
                  previewBytes: _fotoDiriBytes,
                  error: _fotoDiriError,
                  onPressed: () => _chooseDocument(isKtp: false),
                ),
                if (!widget.isDocumentResubmission) ...[
                  const SizedBox(height: AppSpacing.md),
                  CheckboxListTile(
                    value: _acceptedTerms,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Saya menyetujui Syarat & Ketentuan dan Kebijakan Privasi.',
                    ),
                    onChanged: _submitting || provider.loading || accountCreated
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
                    _inlineError(message),
                  ],
                  AppButton(
                    label: 'Baca S&K dan Kebijakan Privasi',
                    variant: AppButtonVariant.text,
                    fullWidth: true,
                    onPressed: () => _openRoute(AppRoutes.profileSettings),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: widget.isDocumentResubmission
                      ? 'Kirim Ulang Dokumen'
                      : 'Daftar',
                  fullWidth: true,
                  isLoading: _submitting,
                  onPressed: _submitting || provider.loading ? null : _submit,
                ),
                if (_submitting) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Mengirim data dan dokumen...',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: widget.isDocumentResubmission
                      ? 'Kembali ke Dashboard'
                      : 'Sudah punya akun? Masuk',
                  variant: AppButtonVariant.text,
                  fullWidth: true,
                  onPressed: () => _openRoute(
                    widget.isDocumentResubmission
                        ? AppRoutes.mitraDashboard
                        : AppRoutes.login,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _rejectionNote(AuthProvider provider) {
    final note = provider.latestMitraDocument?.catatanAdmin;
    if (note == null || note.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Text(
        'Keterangan penolakan: $note',
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: Theme.of(context).colorScheme.error),
      ),
    );
  }

  Widget _documentCard({
    required String label,
    required XFile? selectedFile,
    required Uint8List? previewBytes,
    required String? error,
    required VoidCallback onPressed,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        if (previewBytes != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.memory(
                previewBytes,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(Icons.image_not_supported_outlined),
                ),
              ),
            ),
          )
        else
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                ),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Center(child: Icon(Icons.add_a_photo_outlined)),
            ),
          ),
        if (selectedFile != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(selectedFile.name, textAlign: TextAlign.center),
        ],
        if (error case final message?) ...[
          const SizedBox(height: AppSpacing.xs),
          _inlineError(message),
        ],
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: selectedFile == null ? 'Pilih $label' : 'Ganti $label',
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: _submitting ? null : onPressed,
        ),
      ],
    );
  }

  Widget _inlineError(String message) {
    return Row(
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
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
    );
  }
}

class _RegisterMitraAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const _RegisterMitraAppBar({required this.isDocumentResubmission});

  final bool isDocumentResubmission;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    title: Text(
      isDocumentResubmission ? 'Kirim Ulang Dokumen' : 'Daftar Mitra',
    ),
  );
}

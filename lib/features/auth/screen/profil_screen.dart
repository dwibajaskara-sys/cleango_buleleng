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
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/role_badge.dart';
import '../../../models/profile.dart';
import '../../admin/widgets/admin_navigation_drawer.dart';
import '../../customer/widgets/customer_bottom_navigation.dart';
import '../../mitra/widgets/mitra_bottom_navigation.dart';
import '../provider/profile_provider.dart';
import 'profile_avatar_picker.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key, this.avatarPicker});

  final ProfileAvatarPicker? avatarPicker;

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  static const _maximumAvatarBytes = 2 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _noHpController = TextEditingController();
  final _alamatController = TextEditingController();
  final _areaController = TextEditingController();
  final _rekeningBankController = TextEditingController();
  final _rekeningNoController = TextEditingController();
  final _rekeningNamaController = TextEditingController();

  late final ProfileAvatarPicker _avatarPicker;
  bool _isEditing = false;
  bool _loadingProfile = true;
  bool _logoutInProgress = false;
  String? _loadError;
  String? _avatarPath;
  String? _avatarError;
  Uint8List? _avatarPreview;

  @override
  void initState() {
    super.initState();
    _avatarPicker = widget.avatarPicker ?? ImagePickerProfileAvatarPicker();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  @override
  void dispose() {
    _namaController.dispose();
    _noHpController.dispose();
    _alamatController.dispose();
    _areaController.dispose();
    _rekeningBankController.dispose();
    _rekeningNoController.dispose();
    _rekeningNamaController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loadingProfile = true;
      _loadError = null;
    });
    final provider = context.read<ProfileProvider>();
    final loaded = await provider.loadProfile();
    if (!mounted) {
      return;
    }

    final loadedProfile = provider.profile;
    setState(() {
      _loadingProfile = false;
      _loadError = loaded ? null : provider.error;
      if (loaded && loadedProfile != null) {
        _populateForm(loadedProfile);
      }
    });
    if (!loaded && provider.profile != null) {
      AppSnackBar.showError(
        context,
        provider.error ?? 'Profil gagal dimuat. Silakan coba lagi.',
      );
    }
  }

  void _populateForm(Profile profile) {
    _namaController.text = profile.nama;
    _noHpController.text = profile.noHp ?? '';
    _alamatController.text = profile.alamatDefault ?? '';
    _areaController.text = profile.areaLayanan ?? '';
    _rekeningBankController.text = profile.rekeningBank ?? '';
    _rekeningNoController.text = profile.rekeningNo ?? '';
    _rekeningNamaController.text = profile.rekeningNama ?? '';
  }

  String? _validatePhone(String? value) {
    final normalized = value?.trim().replaceAll(RegExp(r'[\s()-]'), '') ?? '';
    if (normalized.isEmpty) {
      return 'Nomor HP wajib diisi.';
    }
    final phone = normalized.startsWith('+62')
        ? '0${normalized.substring(3)}'
        : normalized;
    if (!RegExp(r'^08\d{8,11}$').hasMatch(phone)) {
      return 'Masukkan nomor HP Indonesia yang diawali 08 atau +62.';
    }
    return null;
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final provider = context.read<ProfileProvider>();
    final currentProfile = provider.profile;
    if (currentProfile == null) {
      return;
    }

    final saved = await provider.updateProfile(
      nama: _namaController.text,
      noHp: _normalizePhone(_noHpController.text),
      alamatDefault: _alamatController.text,
      areaLayanan: _areaController.text,
      rekeningBank: _rekeningBankController.text,
      rekeningNo: _rekeningNoController.text,
      rekeningNama: _rekeningNamaController.text,
    );
    if (!mounted) {
      return;
    }
    if (!saved) {
      AppSnackBar.showError(
        context,
        provider.error ?? 'Profil gagal disimpan. Silakan coba lagi.',
      );
      return;
    }

    setState(() {
      _isEditing = false;
      if (provider.profile case final profile?) {
        _populateForm(profile);
      }
    });
    AppSnackBar.showSuccess(context, 'Profil berhasil diperbarui.');
  }

  String? _normalizePhone(String value) {
    final normalized = value.trim().replaceAll(RegExp(r'[\s()-]'), '');
    if (normalized.isEmpty) {
      return null;
    }
    return normalized.startsWith('+62')
        ? '0${normalized.substring(3)}'
        : normalized;
  }

  Future<void> _pickAvatar() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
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
    );
    if (source == null || !mounted) {
      return;
    }

    try {
      final file = await _avatarPicker.pickImage(source);
      if (file == null) {
        return;
      }
      ImageUploadFileType.fromPath(
        file.name.isEmpty ? file.path : file.name,
        label: 'foto profil',
      );
      final size = await file.length();
      if (!mounted) {
        return;
      }
      if (size == 0 || size > _maximumAvatarBytes) {
        setState(() {
          _avatarError =
              'Ukuran foto profil harus lebih dari 0 dan maksimal 2 MB.';
        });
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) {
        return;
      }
      setState(() {
        _avatarPath = file.path;
        _avatarPreview = bytes;
        _avatarError = null;
      });

      final uploaded = await context.read<ProfileProvider>().uploadAvatar(
        file.path,
      );
      if (!mounted) {
        return;
      }
      if (uploaded) {
        setState(() {
          _avatarPath = null;
          _avatarPreview = null;
        });
        AppSnackBar.showSuccess(context, 'Foto profil berhasil diperbarui.');
      } else {
        setState(() {
          _avatarPath = null;
          _avatarPreview = null;
          _avatarError = context.read<ProfileProvider>().error;
        });
        AppSnackBar.showError(
          context,
          context.read<ProfileProvider>().error ??
              'Foto profil gagal diunggah. Silakan coba lagi.',
        );
      }
    } on PlatformException {
      if (mounted) {
        AppSnackBar.showError(
          context,
          'Foto tidak dapat diakses. Periksa izin kamera atau galeri.',
        );
      }
    } on FormatException catch (exception) {
      if (mounted) {
        setState(() => _avatarError = exception.message);
      }
    } on FileSystemException {
      if (mounted) {
        setState(() {
          _avatarError = 'Foto profil tidak dapat dibaca. Silakan pilih ulang.';
        });
      }
    }
  }

  Future<void> _toggleOnline(bool isOnline) async {
    final provider = context.read<ProfileProvider>();
    final updated = await provider.toggleOnline(isOnline);
    if (!mounted || updated) {
      return;
    }
    AppSnackBar.showError(
      context,
      provider.error ?? 'Status online gagal diperbarui. Silakan coba lagi.',
    );
  }

  Future<void> _logout() async {
    final confirmed = await AppDialog.show(
      context: context,
      title: 'Keluar dari akun?',
      message: 'Anda perlu masuk kembali untuk menggunakan akun ini.',
      confirmLabel: 'Keluar',
      isDanger: true,
    );
    if (!confirmed || !mounted) {
      return;
    }

    setState(() => _logoutInProgress = true);
    final provider = context.read<ProfileProvider>();
    final signedOut = await provider.logout();
    if (!mounted) {
      return;
    }
    setState(() => _logoutInProgress = false);
    if (!signedOut) {
      AppSnackBar.showError(
        context,
        provider.error ?? 'Tidak dapat keluar. Silakan coba lagi.',
      );
      return;
    }

    Navigator.of(context)
        .pushNamedAndRemoveUntil<void>(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();
    final profile = provider.profile;
    final role = profile?.role;
    final drawer = role == ProfileRole.admin
        ? const AdminNavigationDrawer(currentRoute: AppRoutes.profileSettings)
        : null;
    final bottomNavigationBar = switch (role) {
      ProfileRole.pelanggan => const CustomerBottomNavigation(
        currentRoute: AppRoutes.profileSettings,
      ),
      ProfileRole.mitra => const MitraBottomNavigation(
        currentRoute: AppRoutes.profileSettings,
      ),
      _ => null,
    };
    if (_loadingProfile && profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil & Pengaturan')),
        drawer: drawer,
        body: const LoadingState(message: 'Memuat profil...'),
        bottomNavigationBar: bottomNavigationBar,
      );
    }
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil & Pengaturan')),
        drawer: drawer,
        body: ErrorState(
          message:
              _loadError ??
              provider.error ??
              'Data profil tidak ditemukan. Silakan coba lagi.',
          onRetry: _loadProfile,
        ),
        bottomNavigationBar: bottomNavigationBar,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Pengaturan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang profil',
            onPressed: provider.loading || _logoutInProgress
                ? null
                : _loadProfile,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      drawer: drawer,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: AppSpacing.xl * 2,
                      backgroundImage: _avatarPreview != null
                          ? MemoryImage(_avatarPreview!)
                          : _avatarPath != null
                          ? FileImage(File(_avatarPath!))
                          : provider.avatarUrl == null
                          ? null
                          : NetworkImage(provider.avatarUrl!),
                      child:
                          _avatarPreview == null &&
                              _avatarPath == null &&
                              provider.avatarUrl == null
                          ? const Icon(
                              Icons.person_outline,
                              size: AppSpacing.minTouchTarget,
                            )
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton.icon(
                      onPressed: provider.loading || _logoutInProgress
                          ? null
                          : _pickAvatar,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Ganti foto profil'),
                    ),
                    if (_avatarError case final message?) ...[
                      Text(
                        message,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    RoleBadge(role: profile.role),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (profile.role == ProfileRole.mitra)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Status online'),
                  subtitle: Text(
                    profile.isOnline
                        ? 'Anda sedang online'
                        : 'Anda sedang offline',
                  ),
                  value: profile.isOnline,
                  onChanged: provider.loading || _logoutInProgress
                      ? null
                      : _toggleOnline,
                ),
              if (_isEditing) ...[
                AppTextField(
                  label: 'Nama lengkap',
                  controller: _namaController,
                  validator: Validators.requiredField,
                  enabled: !provider.loading,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Email',
                  initialValue: profile.email ?? 'Tidak tersedia',
                  enabled: false,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Nomor HP',
                  controller: _noHpController,
                  validator: _validatePhone,
                  keyboardType: TextInputType.phone,
                  enabled: !provider.loading,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Alamat default',
                  controller: _alamatController,
                  maxLines: 2,
                  enabled: !provider.loading,
                ),
                if (profile.role == ProfileRole.mitra) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Area layanan',
                    controller: _areaController,
                    enabled: !provider.loading,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Nama bank',
                    controller: _rekeningBankController,
                    enabled: !provider.loading,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Nomor rekening',
                    controller: _rekeningNoController,
                    keyboardType: TextInputType.number,
                    enabled: !provider.loading,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Nama pemilik rekening',
                    controller: _rekeningNamaController,
                    enabled: !provider.loading,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Simpan Perubahan',
                  fullWidth: true,
                  isLoading: provider.loading,
                  onPressed: provider.loading ? null : _saveProfile,
                ),
                AppButton(
                  label: 'Batal',
                  variant: AppButtonVariant.text,
                  fullWidth: true,
                  onPressed: provider.loading
                      ? null
                      : () {
                          setState(() {
                            _isEditing = false;
                            _populateForm(profile);
                          });
                        },
                ),
              ] else ...[
                _profileValue('Nama', profile.nama),
                _profileValue('Email', profile.email ?? 'Tidak tersedia'),
                _profileValue('Nomor HP', profile.noHp ?? 'Belum diisi'),
                _profileValue(
                  'Alamat default',
                  profile.alamatDefault ?? 'Belum diisi',
                ),
                if (profile.role == ProfileRole.mitra) ...[
                  _profileValue(
                    'Area layanan',
                    profile.areaLayanan ?? 'Belum diisi',
                  ),
                  _profileValue('Bank', profile.rekeningBank ?? 'Belum diisi'),
                  _profileValue(
                    'Nomor rekening',
                    profile.rekeningNo ?? 'Belum diisi',
                  ),
                  _profileValue(
                    'Nama pemilik rekening',
                    profile.rekeningNama ?? 'Belum diisi',
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Edit Profil',
                  fullWidth: true,
                  onPressed: provider.loading || _logoutInProgress
                      ? null
                      : () => setState(() => _isEditing = true),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              const _TermsAndPrivacy(),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Keluar',
                variant: AppButtonVariant.danger,
                fullWidth: true,
                isLoading: _logoutInProgress,
                onPressed: provider.loading || _logoutInProgress
                    ? null
                    : _logout,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }

  Widget _profileValue(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}

class _TermsAndPrivacy extends StatelessWidget {
  const _TermsAndPrivacy();

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: const Text('Syarat, Ketentuan & Kebijakan Privasi'),
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Text(
            'Syarat & Ketentuan: gunakan aplikasi secara bertanggung jawab '
            'dan berikan informasi yang benar. Kebijakan Privasi: informasi '
            'profil digunakan untuk pengelolaan akun dan layanan CleanGo.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    ],
  );
}

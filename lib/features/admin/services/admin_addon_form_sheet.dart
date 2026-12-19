import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../models/service_addon.dart';
import '../provider/admin_manage_services_provider.dart';

/// Form tambah/edit add-on (bottom sheet). [existing] null -> tambah.
class AdminAddonFormSheet extends StatefulWidget {
  const AdminAddonFormSheet({super.key, this.existing});

  final ServiceAddon? existing;

  @override
  State<AdminAddonFormSheet> createState() => _AdminAddonFormSheetState();
}

class _AdminAddonFormSheetState extends State<AdminAddonFormSheet> {
  late final TextEditingController _namaController;
  late final TextEditingController _hargaController;
  late bool _aktif;
  String? _namaError;
  String? _hargaError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _namaController = TextEditingController(text: e?.nama ?? '');
    _hargaController = TextEditingController(
      text: e != null ? e.harga.toString() : '',
    );
    _aktif = e?.aktif ?? true;
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    final provider = context.read<AdminManageServicesProvider>();
    setState(() {
      _namaError = null;
      _hargaError = null;
    });

    final nama = _namaController.text.trim();
    final hargaText = _hargaController.text.trim();
    final harga = int.tryParse(hargaText);

    if (nama.isEmpty) {
      setState(() => _namaError = 'Nama add-on wajib diisi.');
      return;
    }
    if (hargaText.isEmpty) {
      setState(() => _hargaError = 'Harga wajib diisi.');
      return;
    }
    if (harga == null) {
      setState(() => _hargaError = 'Masukkan angka yang valid.');
      return;
    }
    if (harga < 0) {
      setState(() => _hargaError = 'Harga tidak boleh negatif.');
      return;
    }

    final ok = widget.existing == null
        ? await provider.createAddon(nama: nama, harga: harga, aktif: _aktif)
        : await provider.updateAddon(
            id: widget.existing!.id,
            nama: nama,
            harga: harga,
            aktif: _aktif,
          );

    if (!mounted) return;
    if (ok) {
      AppSnackBar.showSuccess(
        context,
        widget.existing == null
            ? 'Add-on berhasil ditambahkan.'
            : 'Add-on berhasil diperbarui.',
      );
      Navigator.of(context).pop(true);
    } else {
      final err = provider.errorMessage;
      if (err != null) AppSnackBar.showError(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminManageServicesProvider>();
    final isSubmitting = provider.isSubmitting;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'Tambah Add-on' : 'Edit Add-on',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Nama Add-on',
              hintText: 'Contoh: Jendela',
              controller: _namaController,
              enabled: !isSubmitting,
            ),
            if (_namaError != null) _fieldError(_namaError!),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Harga (Rp)',
              hintText: 'Contoh: 15000',
              controller: _hargaController,
              keyboardType: TextInputType.number,
              enabled: !isSubmitting,
            ),
            if (_hargaError != null) _fieldError(_hargaError!),
            const SizedBox(height: AppSpacing.lg),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Aktif'),
              subtitle: const Text(
                'Add-on aktif tampil di pilihan pelanggan.',
              ),
              value: _aktif,
              onChanged:
                  isSubmitting ? null : (v) => setState(() => _aktif = v),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: widget.existing == null ? 'Simpan Add-on' : 'Simpan Perubahan',
              onPressed: isSubmitting ? null : _onSubmit,
              isLoading: isSubmitting,
              fullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldError(String message) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Row(
      children: [
        Icon(
          Icons.error_outline,
          size: AppSpacing.lg,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
      ],
    ),
  );
}
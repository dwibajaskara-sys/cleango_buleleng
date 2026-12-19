import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../models/service.dart';
import '../provider/admin_manage_services_provider.dart';

/// Form tambah/edit layanan (bottom sheet). Bila [existing] null -> tambah;
/// bila tidak null -> edit.
///
/// Mengembalikan true lewat Navigator.pop bila sukses, null/false bila batal.
class AdminServiceFormSheet extends StatefulWidget {
  const AdminServiceFormSheet({super.key, this.existing});

  final Service? existing;

  @override
  State<AdminServiceFormSheet> createState() => _AdminServiceFormSheetState();
}

class _AdminServiceFormSheetState extends State<AdminServiceFormSheet> {
  late final TextEditingController _namaController;
  late final TextEditingController _deskripsiController;
  late final TextEditingController _tarifController;
  late ServiceUnit _satuan;
  late bool _aktif;
  String? _namaError;
  String? _tarifError;
  String? _deskripsiError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _namaController = TextEditingController(text: e?.nama ?? '');
    _deskripsiController = TextEditingController(text: e?.deskripsi ?? '');
    _tarifController = TextEditingController(
      text: e != null ? e.tarifDasar.toString() : '',
    );
    _satuan = e?.satuan ?? ServiceUnit.perOrder;
    _aktif = e?.aktif ?? true;
  }

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    _tarifController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    final provider = context.read<AdminManageServicesProvider>();
    setState(() {
      _namaError = null;
      _tarifError = null;
      _deskripsiError = null;
    });

    final nama = _namaController.text.trim();
    final deskripsi = _deskripsiController.text.trim();
    final tarifText = _tarifController.text.trim();
    final tarif = int.tryParse(tarifText);

    if (nama.isEmpty) {
      setState(() => _namaError = 'Nama layanan wajib diisi.');
      return;
    }
    if (deskripsi.length > 300) {
      setState(() => _deskripsiError = 'Deskripsi maksimal 300 karakter.');
      return;
    }
    if (tarifText.isEmpty) {
      setState(() => _tarifError = 'Tarif dasar wajib diisi.');
      return;
    }
    if (tarif == null) {
      setState(() => _tarifError = 'Masukkan angka yang valid.');
      return;
    }
    if (tarif < 0) {
      setState(() => _tarifError = 'Tarif dasar tidak boleh negatif.');
      return;
    }

    final ok = widget.existing == null
        ? await provider.createService(
            nama: nama,
            deskripsi: deskripsi.isEmpty ? null : deskripsi,
            tarifDasar: tarif,
            satuan: _satuan,
            aktif: _aktif,
          )
        : await provider.updateService(
            id: widget.existing!.id,
            nama: nama,
            deskripsi: deskripsi.isEmpty ? null : deskripsi,
            tarifDasar: tarif,
            satuan: _satuan,
            aktif: _aktif,
          );

    if (!mounted) return;
    if (ok) {
      AppSnackBar.showSuccess(
        context,
        widget.existing == null
            ? 'Layanan berhasil ditambahkan.'
            : 'Layanan berhasil diperbarui.',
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
              widget.existing == null ? 'Tambah Layanan' : 'Edit Layanan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Nama Layanan',
              hintText: 'Contoh: Bersih Kost',
              controller: _namaController,
              enabled: !isSubmitting,
            ),
            if (_namaError != null) _fieldError(_namaError!),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Deskripsi (opsional)',
              hintText: 'Deskripsi singkat layanan',
              controller: _deskripsiController,
              maxLines: 3,
              maxLength: 300,
              enabled: !isSubmitting,
            ),
            if (_deskripsiError != null) _fieldError(_deskripsiError!),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Tarif Dasar (Rp)',
              hintText: 'Contoh: 60000',
              controller: _tarifController,
              keyboardType: TextInputType.number,
              enabled: !isSubmitting,
            ),
            if (_tarifError != null) _fieldError(_tarifError!),
            const SizedBox(height: AppSpacing.lg),
            Text('Satuan', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<ServiceUnit>(
              segments: const [
                ButtonSegment(
                  value: ServiceUnit.perOrder,
                  label: Text('Per Order'),
                ),
                ButtonSegment(
                  value: ServiceUnit.perM2,
                  label: Text('Per m²'),
                ),
                ButtonSegment(
                  value: ServiceUnit.perJam,
                  label: Text('Per Jam'),
                ),
              ],
              selected: {_satuan},
              onSelectionChanged: isSubmitting
                  ? null
                  : (set) => setState(() => _satuan = set.first),
            ),
            const SizedBox(height: AppSpacing.lg),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Aktif'),
              subtitle: const Text(
                'Layanan aktif tampil di katalog pelanggan.',
              ),
              value: _aktif,
              onChanged:
                  isSubmitting ? null : (v) => setState(() => _aktif = v),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: widget.existing == null ? 'Simpan Layanan' : 'Simpan Perubahan',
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
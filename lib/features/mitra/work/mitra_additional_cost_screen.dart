import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/refresh_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/order.dart';
import '../provider/mitra_additional_cost_provider.dart';

/// Screen 17 - Ajukan Biaya Tambahan.
///
/// Menerima argumen route [Order] (order milik mitra, status dikerjakan).
/// Form nominal + alasan; validasi maks. batas persen dari app_settings;
/// RPC ajukan_biaya_tambahan.
///
/// Screen TIDAK memanggil Supabase; semua lewat Provider.
class MitraAdditionalCostScreen extends StatefulWidget {
  const MitraAdditionalCostScreen({super.key});

  @override
  State<MitraAdditionalCostScreen> createState() =>
      _MitraAdditionalCostScreenState();
}

class _MitraAdditionalCostScreenState
    extends State<MitraAdditionalCostScreen> {
  bool _initialized = false;
  final TextEditingController _nominalController = TextEditingController();
  final TextEditingController _alasanController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  String? _nominalError;
  String? _alasanError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Order) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<MitraAdditionalCostProvider>().loadFromOrder(args);
      });
    }
  }

  @override
  void dispose() {
    _nominalController.dispose();
    _alasanController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final provider = context.read<MitraAdditionalCostProvider>();
    await provider.refresh();
    if (!mounted) return;
    final err = provider.errorMessage;
    if (err != null) AppSnackBar.showError(context, err);
  }

  Future<void> _onSubmit() async {
    final provider = context.read<MitraAdditionalCostProvider>();
    // Reset error lokal.
    setState(() {
      _nominalError = null;
      _alasanError = null;
    });

    final nominalText = _nominalController.text.trim();
    final nominal = int.tryParse(nominalText);
    if (nominalText.isEmpty) {
      setState(() => _nominalError = 'Nominal wajib diisi.');
      return;
    }
    if (nominal == null) {
      setState(() => _nominalError = 'Masukkan angka yang valid.');
      return;
    }
    if (nominal <= 0) {
      setState(() => _nominalError = 'Nominal harus lebih dari 0.');
      return;
    }
    if (nominal > provider.batasMaksimalRupiah) {
      setState(() {
        _nominalError =
            'Maksimal ${Formatters.rupiah(provider.batasMaksimalRupiah)} '
            '(${provider.batasPersen}% dari estimasi).';
      });
      return;
    }
    final alasan = _alasanController.text.trim();
    if (alasan.isEmpty) {
      setState(() => _alasanError = 'Alasan wajib diisi.');
      return;
    }

    final confirmed = await AppDialog.show(
      context: context,
      title: 'Ajukan Biaya Tambahan',
      message:
          'Ajukan biaya tambahan ${Formatters.rupiah(nominal)}?\n\n'
          'Pelanggan akan menerima permintaan persetujuan. Biaya hanya '
          'ditambahkan ke total bila pelanggan menyetujui dalam batas waktu.',
      confirmLabel: 'Ajukan',
    );
    if (!confirmed || !mounted) return;

    final ok = await provider.submit(nominal: nominal, alasan: alasan);
    if (!mounted) return;
    if (ok) {
      AppSnackBar.showSuccess(
        context,
        'Biaya tambahan diajukan. Menunggu persetujuan pelanggan.',
      );
      Navigator.of(context).pop(true);
    } else {
      final err = provider.errorMessage;
      if (err != null) AppSnackBar.showError(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MitraAdditionalCostProvider>();
    final args = ModalRoute.of(context)?.settings.arguments;
    final hasValidArgs = args is Order;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajukan Biaya Tambahan'),
        actions: [
          RefreshButton(
            onPressed: _onRefresh,
            isLoading: provider.isRefreshing,
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(provider, hasValidArgs),
      ),
    );
  }

  Widget _buildBody(
    MitraAdditionalCostProvider provider,
    bool hasValidArgs,
  ) {
    if (!hasValidArgs) {
      return ErrorState(
        message: 'Data order tidak tersedia. Kembali ke detail order.',
        onRetry: () => Navigator.of(context).maybePop(),
      );
    }
    if (provider.state == MitraAdditionalCostViewState.loading) {
      return const LoadingState(message: 'Memuat data biaya tambahan...');
    }
    if (provider.state == MitraAdditionalCostViewState.error) {
      return ErrorState(
        message: provider.errorMessage ??
            'Gagal memuat data biaya tambahan. Periksa koneksi Anda.',
        onRetry: _onRefresh,
      );
    }
    final order = provider.order;
    if (order == null) {
      return const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'Order Tidak Ditemukan',
        message: 'Data order tidak tersedia.',
      );
    }
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _buildInfoCard(context, order),
          const SizedBox(height: AppSpacing.lg),
          if (provider.isWaitingApproval)
            _buildWaitingInfo(provider)
          else if (!provider.canSubmit)
            _buildNotAllowedInfo(provider)
          else
            _buildForm(provider),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, Order order) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.kodeOrder,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                StatusBadge(status: order.status),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _kv('Estimasi Harga', Formatters.rupiah(order.estimasiHarga)),
            _kv(
              'Batas biaya tambahan',
              '${context.read<MitraAdditionalCostProvider>().batasPersen}% '
                  'dari estimasi',
            ),
            _kv(
              'Maksimal diajukan',
              Formatters.rupiah(
                context.read<MitraAdditionalCostProvider>().batasMaksimalRupiah,
              ),
              bold: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String label, String value, {bool bold = false}) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(value, style: style),
        ],
      ),
    );
  }

  Widget _buildWaitingInfo(MitraAdditionalCostProvider provider) {
    final order = provider.order!;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Menunggu Persetujuan Pelanggan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            _kv('Nominal diajukan', Formatters.rupiah(order.biayaTambahan)),
            if (order.alasanBiaya != null && order.alasanBiaya!.isNotEmpty)
              _kv('Alasan', order.alasanBiaya!),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Pelanggan akan memutuskan setuju/tolak. Bila tidak dijawab '
              'dalam batas waktu, biaya tambahan ditolak otomatis. Kembali '
              'ke Detail Order untuk memantau status.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotAllowedInfo(MitraAdditionalCostProvider provider) {
    final order = provider.order!;
    final String message;
    if (order.status != OrderStatus.dikerjakan) {
      message =
          'Biaya tambahan hanya bisa diajukan saat status "Sedang dikerjakan". '
          'Status order saat ini: ${order.status.toJson()}.';
    } else if (order.persetujuanBiaya != FeeApproval.tidakAda) {
      message = 'Biaya tambahan sudah pernah diajukan untuk order ini.';
    } else {
      message = 'Biaya tambahan tidak dapat diajukan saat ini.';
    }
    return EmptyState(
      icon: Icons.info_outline,
      title: 'Tidak Dapat Mengajukan',
      message: message,
    );
  }

  Widget _buildForm(MitraAdditionalCostProvider provider) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Form Biaya Tambahan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Nominal (Rp)',
            hintText: 'Contoh: 25000',
            controller: _nominalController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            enabled: !provider.isSubmitting,
          ),
          if (_nominalError != null) ...[
            const SizedBox(height: AppSpacing.xs),
            _fieldError(_nominalError!),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Maksimal ${Formatters.rupiah(provider.batasMaksimalRupiah)} '
            '(${provider.batasPersen}% dari estimasi).',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Alasan',
            hintText:
                'Contoh: ada noda membandel yang butuh cairan pembersih khusus',
            controller: _alasanController,
            maxLines: 3,
            maxLength: 200,
            enabled: !provider.isSubmitting,
          ),
          if (_alasanError != null) ...[
            const SizedBox(height: AppSpacing.xs),
            _fieldError(_alasanError!),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Ajukan Biaya Tambahan',
            icon: Icons.send_outlined,
            onPressed: provider.isSubmitting ? null : _onSubmit,
            isLoading: provider.isSubmitting,
            fullWidth: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Biaya hanya ditambahkan ke total akhir bila pelanggan menyetujui '
            'dalam batas waktu. Bila ditolak atau tidak dijawab, biaya '
            'tambahan tidak berlaku.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _fieldError(String message) => Row(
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
  );
}
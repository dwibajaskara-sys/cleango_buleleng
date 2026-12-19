import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/refresh_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/order.dart';
import '../provider/mitra_work_provider.dart';

/// Screen 16 - Halaman Kerja Mitra.
///
/// Menerima argumen route [Order] (order milik mitra, status menuju_lokasi
/// atau dikerjakan). Mengunggah foto SEBELUM / SESUDAH dengan watermark
/// waktu server + kode order (lewat Provider + ImageWatermark).
///
/// Screen TIDAK memanggil Supabase; semua lewat Provider.
class MitraWorkScreen extends StatefulWidget {
  const MitraWorkScreen({super.key});

  @override
  State<MitraWorkScreen> createState() => _MitraWorkScreenState();
}

class _MitraWorkScreenState extends State<MitraWorkScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Order) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<MitraWorkProvider>().loadFromOrder(args);
      });
    }
  }

  Future<void> _onRefresh() async {
    final provider = context.read<MitraWorkProvider>();
    await provider.refresh();
    if (!mounted) return;
    final err = provider.errorMessage;
    if (err != null) AppSnackBar.showError(context, err);
  }

  Future<void> _onUploadSebelum() async {
    final provider = context.read<MitraWorkProvider>();
    if (provider.order?.fotoSebelumUrl != null) {
      final ok = await AppDialog.show(
        context: context,
        title: 'Ambil Ulang Foto Sebelum',
        message:
            'Foto sebelum sudah ada. Mengambil ulang akan menimpa foto lama. '
            'Lanjutkan?',
        confirmLabel: 'Ambil Ulang',
      );
      if (!ok || !mounted) return;
    }
    final success = await provider.uploadFotoSebelum();
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, 'Foto sebelum berhasil disimpan.');
    } else {
      final err = provider.errorMessage;
      if (err != null) AppSnackBar.showError(context, err);
    }
  }

  Future<void> _onUploadSesudah() async {
    final provider = context.read<MitraWorkProvider>();
    if (provider.order?.fotoSesudahUrl != null) {
      final ok = await AppDialog.show(
        context: context,
        title: 'Ambil Ulang Foto Sesudah',
        message:
            'Foto sesudah sudah ada. Mengambil ulang akan menimpa foto lama. '
            'Lanjutkan?',
        confirmLabel: 'Ambil Ulang',
      );
      if (!ok || !mounted) return;
    }
    final success = await provider.uploadFotoSesudah();
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, 'Foto sesudah berhasil disimpan.');
    } else {
      final err = provider.errorMessage;
      if (err != null) AppSnackBar.showError(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MitraWorkProvider>();
    final args = ModalRoute.of(context)?.settings.arguments;
    final hasValidArgs = args is Order;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Halaman Kerja'),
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

  Widget _buildBody(MitraWorkProvider provider, bool hasValidArgs) {
    if (!hasValidArgs) {
      return ErrorState(
        message: 'Data order tidak tersedia. Kembali ke detail order.',
        onRetry: () => Navigator.of(context).maybePop(),
      );
    }
    if (provider.state == MitraWorkViewState.loading) {
      return const LoadingState(message: 'Memuat halaman kerja...');
    }
    if (provider.state == MitraWorkViewState.error) {
      return ErrorState(
        message: provider.errorMessage ??
            'Gagal memuat halaman kerja. Periksa koneksi Anda.',
        onRetry: _onRefresh,
      );
    }
    if (provider.order == null) {
      return const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'Order Tidak Ditemukan',
        message: 'Data order tidak tersedia.',
      );
    }
    return _buildContent(provider);
  }

  Widget _buildContent(MitraWorkProvider provider) {
    final order = provider.order!;
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // Info order
          Card(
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
                  Text(
                    'Jadwal: ${Formatters.dateTime(order.jadwal)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Foto Sebelum
          _photoSection(
            title: 'Foto Sebelum',
            description:
                'Ambil foto kondisi lokasi sebelum pekerjaan dimulai. '
                'Watermark waktu server & kode order otomatis ditambahkan.',
            signedUrl: provider.fotoSebelumSignedUrl,
            canUpload: provider.canUploadSebelum,
            isUploading: provider.isUploadingSebelum,
            buttonLabel: order.fotoSebelumUrl == null
                ? 'Ambil Foto Sebelum'
                : 'Ambil Ulang Foto Sebelum',
            onUpload: _onUploadSebelum,
            disabledReason: _disabledReasonSebelum(provider),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Foto Sesudah
          _photoSection(
            title: 'Foto Sesudah',
            description:
                'Ambil foto hasil pekerjaan setelah selesai. Watermark waktu '
                'server & kode order otomatis ditambahkan.',
            signedUrl: provider.fotoSesudahSignedUrl,
            canUpload: provider.canUploadSesudah,
            isUploading: provider.isUploadingSesudah,
            buttonLabel: order.fotoSesudahUrl == null
                ? 'Ambil Foto Sesudah'
                : 'Ambil Ulang Foto Sesudah',
            onUpload: _onUploadSesudah,
            disabledReason: _disabledReasonSesudah(provider),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Info langkah berikutnya
          Text(
            order.status == OrderStatus.dikerjakan &&
                    order.fotoSesudahUrl != null
                ? 'Foto sesudah sudah tersimpan. Kembali ke Detail Order dan '
                    'tekan "Tandai Selesai" untuk mengubah status ke menunggu '
                    'pembayaran.'
                : 'Kembali ke Detail Order untuk melanjutkan alur status.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  String? _disabledReasonSebelum(MitraWorkProvider provider) {
    if (provider.canUploadSebelum) return null;
    final s = provider.order?.status;
    if (s == OrderStatus.diambilMitra) {
      return 'Tekan "Mulai Jalan" di Detail Order terlebih dahulu.';
    }
    if (s == OrderStatus.menungguPembayaran || s == OrderStatus.selesai) {
      return 'Pekerjaan sudah selesai.';
    }
    return 'Unggah foto sebelum tidak tersedia untuk status ini.';
  }

  String? _disabledReasonSesudah(MitraWorkProvider provider) {
    if (provider.canUploadSesudah) return null;
    final s = provider.order?.status;
    if (s == OrderStatus.menujuLokasi) {
      return 'Mulai kerja terlebih dahulu di Detail Order.';
    }
    if (s == OrderStatus.diambilMitra) {
      return 'Tekan "Mulai Jalan" lalu "Mulai Kerja" di Detail Order.';
    }
    if (s == OrderStatus.menungguPembayaran || s == OrderStatus.selesai) {
      return 'Pekerjaan sudah selesai.';
    }
    return 'Unggah foto sesudah tidak tersedia untuk status ini.';
  }

  Widget _photoSection({
    required String title,
    required String description,
    required String? signedUrl,
    required bool canUpload,
    required bool isUploading,
    required String buttonLabel,
    required Future<void> Function() onUpload,
    required String? disabledReason,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(description, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.md),
            if (signedUrl != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Image.network(
                    signedUrl,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 200,
                      alignment: Alignment.center,
                      color: AppColors.surface,
                      child: const Text('Foto tidak dapat dimuat'),
                    ),
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        height: 200,
                        alignment: Alignment.center,
                        color: AppColors.surface,
                        child: const CircularProgressIndicator(),
                      );
                    },
                  ),
                ),
              ),
            if (disabledReason != null) ...[
              Text(
                disabledReason,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            AppButton(
              label: buttonLabel,
              icon: Icons.camera_alt_outlined,
              onPressed: (canUpload && !isUploading) ? onUpload : null,
              isLoading: isUploading,
              fullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}
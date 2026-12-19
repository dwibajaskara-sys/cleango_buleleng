import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/order_card.dart';
import '../../../core/widgets/refresh_button.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/order_public.dart';
import '../provider/mitra_dashboard_provider.dart';
import '../widgets/mitra_bottom_navigation.dart';

/// Screen 14 - Dashboard Mitra.
///
/// Menampilkan:
/// - State verifikasi: menunggu / ditolak (+alasan + kirim ulang) /
///   ditangguhkan / terverifikasi.
/// - Toggle Online/Offline (hanya saat terverifikasi & tidak ditangguhkan).
/// - Daftar order masuk dari view orders_public (OrderCard).
/// - Pull-to-refresh + tombol refresh.
///
/// Screen ini TIDAK memanggil Supabase; semua lewat Provider.
class MitraDashboardScreen extends StatefulWidget {
  const MitraDashboardScreen({super.key});

  @override
  State<MitraDashboardScreen> createState() => _MitraDashboardScreenState();
}

class _MitraDashboardScreenState extends State<MitraDashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Panggil load sekali setelah frame pertama (context siap).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<MitraDashboardProvider>();
      provider.load().then((_) {
        if (!mounted) return;
        provider.startPolling();
      });
    });
  }

  @override
  void dispose() {
    // Provider di-dispose oleh ChangeNotifierProvider; stopPolling dijamin
    // di provider.dispose(). Tidak perlu panggil manual di sini.
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final provider = context.read<MitraDashboardProvider>();
    await provider.refresh();
    if (!mounted) return;
    final err = provider.errorMessage;
    if (err != null) {
      AppSnackBar.showError(context, err);
    }
  }

  Future<void> _onToggleOnline(bool value) async {
    final provider = context.read<MitraDashboardProvider>();
    final ok = await provider.toggleOnline(value);
    if (!mounted) return;
    if (!ok) {
      final err = provider.errorMessage ?? 'Gagal mengubah status online.';
      AppSnackBar.showError(context, err);
    }
  }

  void _openOrderDetail(OrderPublic order) {
    Navigator.of(context)
        .pushNamed(AppRoutes.mitraOrderDetail, arguments: order);
  }

  Future<void> _onKirimUlangDokumen() async {
    final confirmed = await AppDialog.show(
      context: context,
      title: 'Kirim Ulang Dokumen',
      message:
          'Anda akan diarahkan ke halaman pendaftaran mitra untuk mengunggah '
          'ulang dokumen verifikasi. Lanjutkan?',
      confirmLabel: 'Lanjutkan',
    );
    if (!confirmed || !mounted) return;
    Navigator.of(context).pushNamed(AppRoutes.mitraResubmitDocuments);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MitraDashboardProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Mitra'),
        actions: [
          RefreshButton(
            onPressed: _onRefresh,
            isLoading: provider.isRefreshing,
          ),
        ],
      ),
      body: SafeArea(child: _buildBody(provider)),
      bottomNavigationBar: const MitraBottomNavigation(
        currentRoute: AppRoutes.mitraDashboard,
      ),
    );
  }

  Widget _buildBody(MitraDashboardProvider provider) {
    if (provider.state == MitraDashboardViewState.loading) {
      return const LoadingState(message: 'Memuat dashboard...');
    }

    if (provider.state == MitraDashboardViewState.error) {
      return ErrorState(
        message:
            provider.errorMessage ??
            'Gagal memuat dashboard. Periksa koneksi Anda.',
        onRetry: () => context.read<MitraDashboardProvider>().load(),
      );
    }

    // state == data
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _MitraWelcomeCard(mitraName: provider.profile?.nama ?? 'Mitra'),
          const SizedBox(height: AppSpacing.xl),
          if (provider.verificationState == MitraVerificationState.ditangguhkan)
            _buildDitangguhkan(context)
          else if (provider.verificationState ==
              MitraVerificationState.menunggu)
            _buildMenunggu(context)
          else if (provider.verificationState == MitraVerificationState.ditolak)
            _buildDitolak(context, provider)
          else
            _buildTerverifikasi(context, provider),
        ],
      ),
    );
  }

  // ---------- State: Ditangguhkan ----------
  Widget _buildDitangguhkan(BuildContext context) {
    return EmptyState(
      icon: Icons.block,
      title: 'Akun Ditangguhkan',
      message:
          'Akun mitra Anda sedang ditangguhkan oleh Admin. Anda belum dapat '
          'menerima order. Hubungi Admin untuk informasi lebih lanjut.',
    );
  }

  // ---------- State: Menunggu verifikasi ----------
  Widget _buildMenunggu(BuildContext context) {
    return EmptyState(
      icon: Icons.hourglass_top,
      title: 'Menunggu Verifikasi',
      message:
          'Dokumen Anda sedang ditinjau Admin. Anda dapat mulai menerima '
          'order setelah akun terverifikasi.',
    );
  }

  // ---------- State: Ditolak ----------
  Widget _buildDitolak(BuildContext context, MitraDashboardProvider provider) {
    final reason = provider.rejectionReason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EmptyState(
          icon: Icons.report_problem_outlined,
          title: 'Dokumen Ditolak',
          message: reason == null || reason.trim().isEmpty
              ? 'Dokumen verifikasi Anda ditolak. Silakan kirim ulang dokumen.'
              : 'Alasan: $reason',
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Kirim Ulang Dokumen',
          icon: Icons.upload_file,
          onPressed: _onKirimUlangDokumen,
          fullWidth: true,
        ),
      ],
    );
  }

  // ---------- State: Terverifikasi ----------
  Widget _buildTerverifikasi(
    BuildContext context,
    MitraDashboardProvider provider,
  ) {
    final profile = provider.profile;
    final isOnline = profile?.isOnline ?? false;
    final isBusy = provider.isTogglingOnline;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Toggle Online/Offline
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: AppSpacing.minTouchTarget,
                  height: AppSpacing.minTouchTarget,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    isOnline
                        ? Icons.wifi_tethering_outlined
                        : Icons.wifi_tethering_off_outlined,
                    color: isOnline
                        ? AppColors.primaryAction
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status Online',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        isOnline
                            ? 'Anda sedang online dan dapat menerima order.'
                            : 'Aktifkan untuk mulai menerima order masuk.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Switch(
                  value: isOnline,
                  onChanged: isBusy ? null : _onToggleOnline,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        _MitraSectionHeading(
          title: 'Order Masuk',
          subtitle: isOnline
              ? 'Order pelanggan yang siap diproses'
              : 'Aktifkan status online untuk menerima order',
          icon: Icons.cleaning_services_outlined,
          count: isOnline ? provider.ordersPublic.length : 0,
        ),
        const SizedBox(height: AppSpacing.md),

        if (!isOnline)
          EmptyState(
            icon: Icons.wifi_tethering_off,
            title: 'Anda Sedang Offline',
            message:
                'Aktifkan status Online di atas untuk melihat order yang '
                'menunggu diambil.',
          )
        else if (provider.ordersPublic.isEmpty)
          const EmptyState(
            icon: Icons.inbox_outlined,
            title: 'Belum Ada Order Masuk',
            message:
                'Order dari pelanggan akan muncul di sini. Tarik ke bawah '
                'atau tekan tombol segarkan untuk memeriksa lagi.',
          )
        else
          ...provider.ordersPublic.map((order) {
            final serviceName =
                provider.serviceNames[order.serviceId] ??
                'Layanan tidak tersedia';
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: OrderCard(
                status: order.status,
                formattedDate: Formatters.dateTime(order.jadwal),
                serviceName: serviceName,
                formattedPrice: Formatters.rupiah(order.estimasiHarga),
                showDistance: true,
                formattedDistance: Formatters.distance(order.jarakPusatKm),
                onTap: () => _openOrderDetail(order),
              ),
            );
          }),
      ],
    );
  }
}

class _MitraWelcomeCard extends StatelessWidget {
  const _MitraWelcomeCard({required this.mitraName});

  final String mitraName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primaryAction,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(
                  Icons.cleaning_services_outlined,
                  color: AppColors.primaryAction,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'MITRA CLEANGO',
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.background,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Selamat datang, $mitraName.',
            style: textTheme.headlineSmall?.copyWith(
              color: AppColors.background,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Kelola status online dan pantau order yang tersedia.',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.background),
          ),
        ],
      ),
    );
  }
}

class _MitraSectionHeading extends StatelessWidget {
  const _MitraSectionHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.count,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: AppSpacing.minTouchTarget,
          height: AppSpacing.minTouchTarget,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(icon, color: AppColors.primaryAction),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(subtitle, style: textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text('$count', style: textTheme.titleSmall),
        ),
      ],
    );
  }
}

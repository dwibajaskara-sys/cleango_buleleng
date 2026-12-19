import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/refresh_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/order.dart';
import '../../../models/rating.dart';
import '../provider/mitra_earnings_provider.dart';
import '../widgets/mitra_bottom_navigation.dart';

/// Screen 18 - Pendapatan, Rating & Riwayat Mitra.
///
/// Tiga tab: Ringkasan, Rating, Riwayat (order selesai).
/// Read-only — tidak ada aksi ubah data.
///
/// Screen TIDAK memanggil Supabase; semua lewat Provider.
class MitraEarningsScreen extends StatefulWidget {
  const MitraEarningsScreen({super.key});

  @override
  State<MitraEarningsScreen> createState() => _MitraEarningsScreenState();
}

class _MitraEarningsScreenState extends State<MitraEarningsScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MitraEarningsProvider>().load();
    });
  }

  Future<void> _onRefresh() async {
    final provider = context.read<MitraEarningsProvider>();
    await provider.refresh();
    if (!mounted) return;
    final err = provider.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MitraEarningsProvider>();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pendapatan & Rating'),
          actions: [
            RefreshButton(
              onPressed: _onRefresh,
              isLoading: provider.isRefreshing,
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Ringkasan'),
              Tab(text: 'Rating'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        body: SafeArea(
          child: _buildBody(provider),
        ),
        bottomNavigationBar: const MitraBottomNavigation(
          currentRoute: AppRoutes.mitraEarnings,
        ),
      ),
    );
  }

  Widget _buildBody(MitraEarningsProvider provider) {
    if (provider.state == MitraEarningsViewState.loading) {
      return const LoadingState(message: 'Memuat data pendapatan...');
    }
    if (provider.state == MitraEarningsViewState.error) {
      return ErrorState(
        message: provider.errorMessage ??
            'Gagal memuat data pendapatan. Periksa koneksi Anda.',
        onRetry: () => context.read<MitraEarningsProvider>().load(),
      );
    }
    return TabBarView(
      children: [
        _buildSummaryTab(provider),
        _buildRatingTab(provider),
        _buildHistoryTab(provider),
      ],
    );
  }

  // =====================================================================
  // TAB RINGKASAN
  // =====================================================================
  Widget _buildSummaryTab(MitraEarningsProvider provider) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _summaryCard(
            title: 'Total Pendapatan',
            value: Formatters.rupiah(provider.totalPendapatan),
            icon: Icons.account_balance_wallet_outlined,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _smallStatCard(
                  title: 'Order Selesai',
                  value: '${provider.jumlahOrderSelesai}',
                  icon: Icons.check_circle_outline,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _smallStatCard(
                  title: 'Rata-rata / Order',
                  value: Formatters.rupiah(provider.rataRataPerOrder),
                  icon: Icons.trending_up,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _smallStatCard(
                  title: 'Rating Rata-rata',
                  value: provider.ratingRata.toStringAsFixed(1),
                  icon: Icons.star_outline,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _smallStatCard(
                  title: 'Total Biaya Jarak',
                  value: Formatters.rupiah(provider.totalBiayaJarak),
                  icon: Icons.route_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Ringkasan dihitung dari order berstatus "Selesai" milik Anda.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primaryAction),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.primaryAction,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _smallStatCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: AppSpacing.xl, color: AppColors.primaryAction),
            const SizedBox(height: AppSpacing.sm),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // TAB RATING
  // =====================================================================
  Widget _buildRatingTab(MitraEarningsProvider provider) {
    if (provider.ratings.isEmpty) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            AspectRatio(
              aspectRatio: 1.2,
              child: EmptyState(
                icon: Icons.star_border,
                title: 'Belum Ada Rating',
                message:
                    'Rating dari pelanggan setelah order selesai akan tampil '
                    'di sini.',
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: provider.ratings.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _ratingSummaryCard(provider);
          }
          return _ratingCard(provider, provider.ratings[index - 1]);
        },
      ),
    );
  }

  Widget _ratingSummaryCard(MitraEarningsProvider provider) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Text(
              provider.ratingRata.toStringAsFixed(1),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.primaryAction,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _starRow(provider.ratingRata.round()),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Dari ${provider.ratings.length} ulasan pelanggan',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ratingCard(MitraEarningsProvider provider, Rating rating) {
    final kodeOrder =
        provider.orderKodeById[rating.orderId] ?? rating.orderId;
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
                    kodeOrder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  Formatters.date(rating.createdAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _starRow(rating.bintang),
            if (rating.ulasan != null && rating.ulasan!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                rating.ulasan!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Baris bintang 1–5. [bintang] 0–5 (int). Dipakai di ringkasan & kartu.
  Widget _starRow(int bintang) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < bintang;
        return Icon(
          filled ? Icons.star : Icons.star_border,
          size: AppSpacing.lg,
          color: filled ? AppColors.statusWaiting : AppColors.divider,
        );
      }),
    );
  }

  // =====================================================================
  // TAB RIWAYAT
  // =====================================================================
  Widget _buildHistoryTab(MitraEarningsProvider provider) {
    if (provider.completedOrders.isEmpty) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            AspectRatio(
              aspectRatio: 1.2,
              child: EmptyState(
                icon: Icons.history,
                title: 'Belum Ada Order Selesai',
                message: 'Order yang telah selesai akan tampil di sini.',
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: provider.completedOrders.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) =>
            _orderHistoryCard(provider, provider.completedOrders[index]),
      ),
    );
  }

  Widget _orderHistoryCard(
    MitraEarningsProvider provider,
    Order order,
  ) {
    final serviceName =
        provider.serviceNames[order.serviceId] ?? 'Layanan tidak tersedia';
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                StatusBadge(status: order.status),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              serviceName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              Formatters.dateTime(order.createdAt),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              Formatters.rupiah(order.hargaFinal),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.primaryAction,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
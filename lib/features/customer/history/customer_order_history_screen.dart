import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../core/widgets/order_card.dart';
import '../../../models/order.dart';
import '../../../models/order_history_entry.dart';
import '../provider/customer_order_history_provider.dart';
import '../widgets/customer_bottom_navigation.dart';

class CustomerOrderHistoryScreen extends StatefulWidget {
  const CustomerOrderHistoryScreen({super.key});

  @override
  State<CustomerOrderHistoryScreen> createState() =>
      _CustomerOrderHistoryScreenState();
}

class _CustomerOrderHistoryScreenState
    extends State<CustomerOrderHistoryScreen> {
  late CustomerOrderHistoryProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<CustomerOrderHistoryProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _provider.start();
    });
  }

  @override
  void dispose() {
    unawaited(_provider.stop());
    super.dispose();
  }

  Future<void> _openOrder(OrderHistoryEntry entry) async {
    final historyData = context.read<CustomerOrderHistoryProvider>().data;
    if (historyData?.isOffline ?? true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Detail pesanan memerlukan koneksi internet.'),
        ),
      );
      return;
    }

    final order = entry.order;
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Detail pesanan belum tersedia. Muat ulang riwayat.'),
        ),
      );
      return;
    }

    await Navigator.of(context)
        .pushNamed<void>(AppRoutes.orderTimeline, arguments: order);
    if (mounted) {
      await context.read<CustomerOrderHistoryProvider>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerOrderHistoryProvider>();
    if (provider.isLoading && provider.data == null) {
      return const Scaffold(
        appBar: _HistoryAppBar(),
        body: LoadingState(message: 'Memuat riwayat pesanan...'),
      );
    }
    if (provider.data == null) {
      return Scaffold(
        appBar: const _HistoryAppBar(),
        body: ErrorState(
          message: 'Gagal memuat riwayat pesanan: ${provider.error}',
          onRetry: provider.load,
        ),
      );
    }

    final historyData = provider.data!;
    final filteredEntries = provider.selectedStatus == 'all'
        ? historyData.entries
        : historyData.entries
              .where(
                (entry) => entry.status.toJson() == provider.selectedStatus,
              )
              .toList(growable: false);

    return Scaffold(
      appBar: _HistoryAppBar(
        onRefresh: provider.isFetching ? null : provider.load,
      ),
      body: Column(
        children: [
          if (historyData.isOffline) const OfflineBanner(),
          if (historyData.warning != null)
            _HistoryNotice(
              isOffline: historyData.isOffline,
              error: historyData.warning!,
            ),
          if (provider.error != null)
            _HistoryNotice(
              isOffline: historyData.isOffline,
              error: provider.error!,
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: provider.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  _StatusFilter(
                    selectedStatus: provider.selectedStatus,
                    onChanged: (status) {
                      if (status != null) {
                        provider.setSelectedStatus(status);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (filteredEntries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xl),
                      child: EmptyState(
                        icon: Icons.history,
                        title: provider.selectedStatus == 'all'
                            ? 'Belum ada riwayat pesanan'
                            : 'Tidak ada pesanan dengan status ini',
                        message: historyData.isOffline
                            ? 'Tidak ada data riwayat tersimpan di perangkat '
                                  'untuk ditampilkan secara offline.'
                            : 'Pesanan Anda akan tampil di sini.',
                      ),
                    )
                  else
                    for (final entry in filteredEntries) ...[
                      _HistoryOrderCard(
                        entry: entry,
                        onTap: () => _openOrder(entry),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const CustomerBottomNavigation(
        currentRoute: AppRoutes.customerHistory,
      ),
    );
  }
}

class _HistoryAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _HistoryAppBar({this.onRefresh});

  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) => AppBar(
    title: const Text('Riwayat Pesanan'),
    actions: [
      if (onRefresh != null)
        IconButton(
          tooltip: 'Muat ulang',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh),
        ),
    ],
  );

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _HistoryNotice extends StatelessWidget {
  const _HistoryNotice({required this.isOffline, required this.error});

  final bool isOffline;
  final Object error;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: Theme.of(context).colorScheme.errorContainer,
    padding: const EdgeInsets.all(AppSpacing.sm),
    child: Text(
      isOffline
          ? 'Gagal memuat data terbaru. Menampilkan cache lokal: $error'
          : 'Riwayat dimuat, tetapi cache lokal gagal diperbarui: $error',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.selectedStatus, required this.onChanged});

  final String selectedStatus;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: selectedStatus,
    decoration: const InputDecoration(
      labelText: 'Filter status',
      border: OutlineInputBorder(),
    ),
    items: [
      const DropdownMenuItem(value: 'all', child: Text('Semua status')),
      for (final status in OrderStatus.values)
        DropdownMenuItem(
          value: status.toJson(),
          child: Text(_statusLabel(status)),
        ),
    ],
    onChanged: onChanged,
  );
}

class _HistoryOrderCard extends StatelessWidget {
  const _HistoryOrderCard({required this.entry, required this.onTap});

  final OrderHistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final price = entry.status == OrderStatus.menungguMitra
        ? entry.estimasiHarga
        : entry.hargaFinal;
    return OrderCard(
      status: entry.status,
      formattedDate: Formatters.date(entry.createdAt),
      serviceName: entry.serviceName,
      formattedPrice: Formatters.rupiah(price),
      showDistance: false,
      onTap: onTap,
    );
  }
}

String _statusLabel(OrderStatus status) => switch (status) {
  OrderStatus.menungguMitra => 'Menunggu mitra',
  OrderStatus.diambilMitra => 'Diambil mitra',
  OrderStatus.menujuLokasi => 'Menuju lokasi',
  OrderStatus.dikerjakan => 'Sedang dikerjakan',
  OrderStatus.menungguPembayaran => 'Menunggu pembayaran',
  OrderStatus.selesai => 'Selesai',
  OrderStatus.dibatalkanPelanggan => 'Dibatalkan pelanggan',
  OrderStatus.kedaluwarsa => 'Kedaluwarsa',
  OrderStatus.dispute => 'Dalam sengketa',
};

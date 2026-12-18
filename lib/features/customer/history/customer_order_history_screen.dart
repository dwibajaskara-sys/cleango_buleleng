import 'dart:async';

import 'package:flutter/material.dart';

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
import 'customer_order_history_data.dart';

class CustomerOrderHistoryScreen extends StatefulWidget {
  const CustomerOrderHistoryScreen({super.key, required this.dataSource});

  final CustomerOrderHistoryDataSource dataSource;

  @override
  State<CustomerOrderHistoryScreen> createState() =>
      _CustomerOrderHistoryScreenState();
}

class _CustomerOrderHistoryScreenState
    extends State<CustomerOrderHistoryScreen> {
  CustomerOrderHistoryData? _historyData;
  StreamSubscription<bool>? _connectivitySubscription;
  Object? _loadError;
  String _selectedStatus = 'all';
  bool _isLoading = true;
  bool _isFetching = false;
  bool _reloadRequested = false;

  @override
  void initState() {
    super.initState();
    _connectivitySubscription = widget.dataSource.connectivityChanges.listen(
      _onConnectivityChanged,
      onError: (Object error, StackTrace stackTrace) {
        if (mounted) {
          setState(() => _loadError = error);
        }
      },
    );
    unawaited(_loadHistory());
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  void _onConnectivityChanged(bool isOnline) {
    final historyData = _historyData;
    if (historyData != null && historyData.isOffline == !isOnline) {
      return;
    }
    if (_isFetching) {
      _reloadRequested = true;
      return;
    }
    unawaited(_loadHistory());
  }

  Future<void> _loadHistory() async {
    if (_isFetching) {
      return;
    }
    _isFetching = true;
    if (mounted) {
      setState(() {
        _isLoading = _historyData == null;
        _loadError = null;
      });
    }

    try {
      final historyData = await widget.dataSource.loadHistory();
      if (mounted) {
        setState(() {
          _historyData = historyData;
          _loadError = null;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loadError = error;
          _isLoading = false;
        });
      }
    } finally {
      _isFetching = false;
      if (_reloadRequested && mounted) {
        _reloadRequested = false;
        unawaited(_loadHistory());
      }
    }
  }

  Future<void> _openOrder(OrderHistoryEntry entry) async {
    final historyData = _historyData;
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
      await _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _historyData == null) {
      return const Scaffold(
        appBar: _HistoryAppBar(),
        body: LoadingState(message: 'Memuat riwayat pesanan...'),
      );
    }
    if (_historyData == null) {
      return Scaffold(
        appBar: const _HistoryAppBar(),
        body: ErrorState(
          message: 'Gagal memuat riwayat pesanan: $_loadError',
          onRetry: () => unawaited(_loadHistory()),
        ),
      );
    }

    final historyData = _historyData!;
    final filteredEntries = _selectedStatus == 'all'
        ? historyData.entries
        : historyData.entries
              .where((entry) => entry.status.toJson() == _selectedStatus)
              .toList(growable: false);

    return Scaffold(
      appBar: _HistoryAppBar(
        onRefresh: _isFetching ? null : () => unawaited(_loadHistory()),
      ),
      body: Column(
        children: [
          if (historyData.isOffline) const OfflineBanner(),
          if (historyData.warning != null)
            _HistoryNotice(
              isOffline: historyData.isOffline,
              error: historyData.warning!,
            ),
          if (_loadError != null)
            _HistoryNotice(
              isOffline: historyData.isOffline,
              error: _loadError!,
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadHistory,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  _StatusFilter(
                    selectedStatus: _selectedStatus,
                    onChanged: (status) {
                      if (status != null) {
                        setState(() => _selectedStatus = status);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (filteredEntries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xl),
                      child: EmptyState(
                        icon: Icons.history,
                        title: _selectedStatus == 'all'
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

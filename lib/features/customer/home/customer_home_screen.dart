import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/order_card.dart';
import '../../../core/widgets/refresh_button.dart';
import '../../../models/order.dart';
import '../../../models/service.dart';
import 'customer_home_data.dart';
import '../provider/customer_home_provider.dart';
import '../widgets/customer_bottom_navigation.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  late CustomerHomeProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<CustomerHomeProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _provider.start();
    });
  }

  @override
  void dispose() {
    _provider.stopPolling();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerHomeProvider>();
    final Widget content;
    if (provider.state == CustomerHomeState.loading) {
      content = const LoadingState(message: 'Memuat layanan...');
    } else if (provider.state == CustomerHomeState.error) {
      content = ErrorState(
        message: 'Gagal memuat beranda: ${provider.error}',
        onRetry: provider.load,
      );
    } else if (provider.data == null) {
      content = ErrorState(
        message: 'Data beranda tidak tersedia.',
        onRetry: provider.load,
      );
    } else {
      content = _HomeContent(data: provider.data!);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('CleanGo'),
        actions: [
          RefreshButton(
            onPressed: provider.refresh,
            isLoading: provider.isRefreshing,
          ),
        ],
      ),
      body: SafeArea(child: content),
      bottomNavigationBar: const CustomerBottomNavigation(
        currentRoute: AppRoutes.customerHome,
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.data});

  final CustomerHomeData data;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          'Bersih Terpercaya, Cepat dan Harga Mempesona.',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Pilih layanan kebersihan yang sesuai dengan kebutuhanmu.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (data.activeOrders.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Text('Pesanan aktif', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          for (final order in data.activeOrders) ...[
            _ActiveOrderCard(order: order, serviceNames: data.serviceNames),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
        const SizedBox(height: AppSpacing.xl),
        Text('Pilih layanan', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        if (data.services.isEmpty)
          const EmptyState(
            icon: Icons.cleaning_services_outlined,
            title: 'Layanan belum tersedia',
            message: 'Silakan coba lagi nanti.',
          )
        else
          for (final service in data.services) ...[
            _ServiceCard(service: service),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}

class _ActiveOrderCard extends StatelessWidget {
  const _ActiveOrderCard({required this.order, required this.serviceNames});

  final Order order;
  final Map<String, String> serviceNames;

  @override
  Widget build(BuildContext context) {
    final price = order.status == OrderStatus.menungguMitra
        ? order.estimasiHarga
        : order.hargaFinal;

    return OrderCard(
      status: order.status,
      formattedDate: Formatters.date(order.createdAt),
      serviceName: serviceNames[order.serviceId] ?? 'Layanan tidak tersedia',
      formattedPrice: Formatters.rupiah(price),
      showDistance: false,
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.orderTimeline,
        arguments: order,
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service});

  final Service service;

  @override
  Widget build(BuildContext context) {
    final unitLabel = switch (service.satuan) {
      ServiceUnit.perOrder => 'per layanan',
      ServiceUnit.perM2 => 'per m²',
      ServiceUnit.perJam => 'per jam',
    };

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: InkWell(
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.serviceDetail,
          arguments: service,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.cleaning_services_outlined, size: AppSpacing.xl),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.nama,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (service.deskripsi case final description?) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        description,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${Formatters.rupiah(service.tarifDasar)} $unitLabel',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

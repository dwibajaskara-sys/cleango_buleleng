import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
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
        const _WelcomeCard(),
        if (data.activeOrders.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          _SectionHeading(
            title: 'Pesanan aktif',
            subtitle: 'Pantau pesanan yang sedang berjalan',
            icon: Icons.receipt_long_outlined,
            count: data.activeOrders.length,
          ),
          const SizedBox(height: AppSpacing.md),
          for (final order in data.activeOrders) ...[
            _ActiveOrderCard(order: order, serviceNames: data.serviceNames),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
        const SizedBox(height: AppSpacing.xl),
        _SectionHeading(
          title: 'Pilih layanan',
          subtitle: 'Temukan layanan yang sesuai kebutuhan',
          icon: Icons.cleaning_services_outlined,
          count: data.services.length,
        ),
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

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard();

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
                  Icons.auto_awesome_outlined,
                  color: AppColors.primaryAction,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'LAYANAN KEBERSIHAN TERPERCAYA',
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.background,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Rumah bersih, waktu lebih lega.',
            style: textTheme.headlineSmall?.copyWith(
              color: AppColors.background,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Pilih layanan kebersihan yang sesuai dengan kebutuhan Anda.',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.background),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(
                  Icons.cleaning_services_outlined,
                  color: AppColors.primaryAction,
                ),
              ),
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
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(color: AppColors.primaryAction),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

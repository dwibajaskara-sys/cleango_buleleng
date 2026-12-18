import 'package:flutter/material.dart';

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
import '../repository/customer_home_repository.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key, required this.dataSource});

  final CustomerHomeDataSource dataSource;

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  late Future<CustomerHomeData> _homeFuture;

  @override
  void initState() {
    super.initState();
    _homeFuture = widget.dataSource.loadHome();
  }

  void _reload() {
    setState(() {
      _homeFuture = widget.dataSource.loadHome();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<CustomerHomeData>(
    future: _homeFuture,
    builder: (context, snapshot) {
      final isLoading = snapshot.connectionState == ConnectionState.waiting;
      final Widget content;
      if (isLoading) {
        content = const LoadingState(message: 'Memuat layanan...');
      } else if (snapshot.hasError) {
        content = ErrorState(
          message: 'Gagal memuat beranda: ${snapshot.error}',
          onRetry: _reload,
        );
      } else if (!snapshot.hasData) {
        content = ErrorState(
          message: 'Data beranda tidak tersedia.',
          onRetry: _reload,
        );
      } else {
        content = _HomeContent(data: snapshot.data!);
      }

      return Scaffold(
        appBar: AppBar(
          title: const Text('CleanGo'),
          actions: [RefreshButton(onPressed: _reload, isLoading: isLoading)],
        ),
        body: SafeArea(child: content),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: 0,
          onTap: (index) {
            switch (index) {
              case 1:
                Navigator.pushNamed(context, AppRoutes.customerHistory);
                break;
              case 2:
                Navigator.pushNamed(context, AppRoutes.profileSettings);
                break;
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profil',
            ),
          ],
        ),
      );
    },
  );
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

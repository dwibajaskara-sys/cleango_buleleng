import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/refresh_button.dart';
import '../../../models/service.dart';
import '../../../models/service_addon.dart';
import '../provider/customer_service_detail_provider.dart';

class CustomerServiceDetailScreen extends StatefulWidget {
  const CustomerServiceDetailScreen({super.key, required this.service});

  final Service service;

  @override
  State<CustomerServiceDetailScreen> createState() =>
      _CustomerServiceDetailScreenState();
}

class _CustomerServiceDetailScreenState
    extends State<CustomerServiceDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CustomerServiceDetailProvider>().loadAddons();
    });
  }

  @override
  Widget build(BuildContext context) {
    final addonProvider = context.watch<CustomerServiceDetailProvider>();
    final unitLabel = switch (widget.service.satuan) {
      ServiceUnit.perOrder => 'per layanan',
      ServiceUnit.perM2 => 'per m²',
      ServiceUnit.perJam => 'per jam',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Layanan'),
        actions: [
          RefreshButton(
            onPressed: addonProvider.refreshAddons,
            isLoading:
                addonProvider.isRefreshing ||
                addonProvider.state == CustomerServiceDetailState.loading,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Icon(
              Icons.cleaning_services_outlined,
              size: AppSpacing.minTouchTarget,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              widget.service.nama,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              widget.service.deskripsi ?? 'Deskripsi layanan belum tersedia.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.xl),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tarif dasar',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        '${Formatters.rupiah(widget.service.tarifDasar)} '
                        '$unitLabel',
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Add-on opsional',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            _AddonList(provider: addonProvider),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AppButton(
            label: 'Pesan Layanan',
            icon: Icons.shopping_bag_outlined,
            fullWidth: true,
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.orderForm,
              arguments: widget.service,
            ),
          ),
        ),
      ),
    );
  }
}

class _AddonList extends StatelessWidget {
  const _AddonList({required this.provider});

  final CustomerServiceDetailProvider provider;

  @override
  Widget build(BuildContext context) {
    if (provider.state == CustomerServiceDetailState.loading) {
      return const LoadingState(message: 'Memuat add-on...');
    }
    if (provider.state == CustomerServiceDetailState.error) {
      return ErrorState(
        message: 'Gagal memuat add-on: ${provider.error}',
        onRetry: provider.loadAddons,
      );
    }
    if (provider.addons.isEmpty) {
      return const EmptyState(
        icon: Icons.add_circle_outline,
        title: 'Belum ada add-on',
        message: 'Saat ini tidak ada add-on yang tersedia.',
      );
    }
    return Column(
      children: [
        if (provider.error != null) ...[
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: ListTile(
              title: Text('Gagal memperbarui add-on: ${provider.error}'),
              trailing: IconButton(
                tooltip: 'Coba lagi',
                onPressed: provider.refreshAddons,
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        for (final addon in provider.addons) ...[
          _AddonCard(addon: addon),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _AddonCard extends StatelessWidget {
  const _AddonCard({required this.addon});

  final ServiceAddon addon;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            const Icon(Icons.add_circle_outline),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                addon.nama,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '+${Formatters.rupiah(addon.harga)}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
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
import '../../../models/service.dart';
import '../../../models/service_addon.dart';
import '../provider/admin_manage_services_provider.dart';
import 'admin_addon_form_sheet.dart';
import 'admin_service_form_sheet.dart';
import '../widgets/admin_navigation_drawer.dart';

/// Screen 20 - Admin: Kelola Layanan & Tarif.
///
/// Dua tab: Layanan (services) dan Add-on (service_addons).
/// CRUD lewat bottom sheet form; hapus/toggle lewat Provider.
/// Screen TIDAK memanggil Supabase; semua lewat Provider.
class AdminManageServicesScreen extends StatefulWidget {
  const AdminManageServicesScreen({super.key});

  @override
  State<AdminManageServicesScreen> createState() =>
      _AdminManageServicesScreenState();
}

class _AdminManageServicesScreenState
    extends State<AdminManageServicesScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminManageServicesProvider>().load();
    });
  }

  Future<void> _onRefresh() async {
    final provider = context.read<AdminManageServicesProvider>();
    await provider.refresh();
    if (!mounted) return;
    final err = provider.errorMessage;
    if (err != null) AppSnackBar.showError(context, err);
  }

  Future<void> _openServiceForm({Service? existing}) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AdminServiceFormSheet(existing: existing),
    );
  }

  Future<void> _openAddonForm({ServiceAddon? existing}) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AdminAddonFormSheet(existing: existing),
    );
  }

  Future<void> _onDeleteService(Service service) async {
    final provider = context.read<AdminManageServicesProvider>();
    final ok = await AppDialog.show(
      context: context,
      title: 'Hapus Layanan',
      message:
          'Hapus layanan "${service.nama}"? Tindakan ini tidak dapat '
          'dibatalkan. Bila layanan sudah dipakai order, nonaktifkan saja.',
      confirmLabel: 'Hapus',
      isDanger: true,
    );
    if (!ok || !mounted) return;
    final success = await provider.deleteService(service.id);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, 'Layanan dihapus.');
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal menghapus layanan.',
      );
    }
  }

  Future<void> _onToggleService(Service service, bool aktif) async {
    final provider = context.read<AdminManageServicesProvider>();
    final success = await provider.toggleServiceAktif(service, aktif);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(
        context,
        aktif ? 'Layanan diaktifkan.' : 'Layanan dinonaktifkan.',
      );
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal mengubah status layanan.',
      );
    }
  }

  Future<void> _onDeleteAddon(ServiceAddon addon) async {
    final provider = context.read<AdminManageServicesProvider>();
    final ok = await AppDialog.show(
      context: context,
      title: 'Hapus Add-on',
      message:
          'Hapus add-on "${addon.nama}"? Tindakan ini tidak dapat dibatalkan. '
          'Bila sudah dipakai order, nonaktifkan saja.',
      confirmLabel: 'Hapus',
      isDanger: true,
    );
    if (!ok || !mounted) return;
    final success = await provider.deleteAddon(addon.id);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, 'Add-on dihapus.');
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal menghapus add-on.',
      );
    }
  }

  Future<void> _onToggleAddon(ServiceAddon addon, bool aktif) async {
    final provider = context.read<AdminManageServicesProvider>();
    final success = await provider.toggleAddonAktif(addon, aktif);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(
        context,
        aktif ? 'Add-on diaktifkan.' : 'Add-on dinonaktifkan.',
      );
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal mengubah status add-on.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminManageServicesProvider>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kelola Layanan & Tarif'),
          actions: [
            RefreshButton(
              onPressed: _onRefresh,
              isLoading: provider.isRefreshing,
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Layanan'),
              Tab(text: 'Add-on'),
            ],
          ),
        ),
        drawer: const AdminNavigationDrawer(
          currentRoute: AppRoutes.adminManageServices,
        ),
        body: SafeArea(
          child: _buildBody(provider),
        ),
        floatingActionButton: provider.state == AdminManageServicesViewState.data
            ? Builder(
                builder: (context) {
                  final tabIndex = DefaultTabController.of(context).index;
                  return FloatingActionButton(
                    onPressed: () {
                      if (tabIndex == 0) {
                        _openServiceForm();
                      } else {
                        _openAddonForm();
                      }
                    },
                    child: const Icon(Icons.add),
                  );
                },
              )
            : null,
      ),
    );
  }

  Widget _buildBody(AdminManageServicesProvider provider) {
    if (provider.state == AdminManageServicesViewState.loading) {
      return const LoadingState(message: 'Memuat layanan...');
    }
    if (provider.state == AdminManageServicesViewState.error) {
      return ErrorState(
        message: provider.errorMessage ??
            'Gagal memuat data layanan. Periksa koneksi Anda.',
        onRetry: () => context.read<AdminManageServicesProvider>().load(),
      );
    }
    return TabBarView(
      children: [
        _buildServiceTab(provider),
        _buildAddonTab(provider),
      ],
    );
  }

  Widget _buildServiceTab(AdminManageServicesProvider provider) {
    if (provider.services.isEmpty) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            AspectRatio(
              aspectRatio: 1.2,
              child: EmptyState(
                icon: Icons.cleaning_services_outlined,
                title: 'Belum Ada Layanan',
                message: 'Tambahkan layanan dengan tombol + di kanan bawah.',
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
        itemCount: provider.services.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) =>
            _buildServiceCard(provider, provider.services[index]),
      ),
    );
  }

  Widget _buildAddonTab(AdminManageServicesProvider provider) {
    if (provider.addons.isEmpty) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            AspectRatio(
              aspectRatio: 1.2,
              child: EmptyState(
                icon: Icons.add_circle_outline,
                title: 'Belum Ada Add-on',
                message: 'Tambahkan add-on dengan tombol + di kanan bawah.',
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
        itemCount: provider.addons.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) =>
            _buildAddonCard(provider, provider.addons[index]),
      ),
    );
  }

  Widget _buildServiceCard(
    AdminManageServicesProvider provider,
    Service service,
  ) {
    final isProcessing = provider.processingId == service.id;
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
                    service.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _aktifBadge(service.aktif),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${Formatters.rupiah(service.tarifDasar)} · ${_satuanLabel(service.satuan)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (service.deskripsi != null && service.deskripsi!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                service.deskripsi!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Edit',
                    variant: AppButtonVariant.secondary,
                    onPressed: isProcessing
                        ? null
                        : () => _openServiceForm(existing: service),
                    fullWidth: true,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton(
                    label: 'Hapus',
                    variant: AppButtonVariant.danger,
                    onPressed: isProcessing
                        ? null
                        : () => _onDeleteService(service),
                    isLoading: isProcessing,
                    fullWidth: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(service.aktif ? 'Aktif' : 'Nonaktif'),
              subtitle: Text(
                service.aktif
                    ? 'Tampil di katalog pelanggan.'
                    : 'Disembunyikan dari katalog pelanggan.',
              ),
              value: service.aktif,
              onChanged: isProcessing
                  ? null
                  : (v) => _onToggleService(service, v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddonCard(
    AdminManageServicesProvider provider,
    ServiceAddon addon,
  ) {
    final isProcessing = provider.processingId == addon.id;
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
                    addon.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _aktifBadge(addon.aktif),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              Formatters.rupiah(addon.harga),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Edit',
                    variant: AppButtonVariant.secondary,
                    onPressed: isProcessing
                        ? null
                        : () => _openAddonForm(existing: addon),
                    fullWidth: true,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton(
                    label: 'Hapus',
                    variant: AppButtonVariant.danger,
                    onPressed: isProcessing
                        ? null
                        : () => _onDeleteAddon(addon),
                    isLoading: isProcessing,
                    fullWidth: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(addon.aktif ? 'Aktif' : 'Nonaktif'),
              subtitle: Text(
                addon.aktif
                    ? 'Tampil di pilihan pelanggan.'
                    : 'Disembunyikan dari pilihan pelanggan.',
              ),
              value: addon.aktif,
              onChanged: isProcessing
                  ? null
                  : (v) => _onToggleAddon(addon, v),
            ),
          ],
        ),
      ),
    );
  }

  String _satuanLabel(ServiceUnit satuan) => switch (satuan) {
    ServiceUnit.perOrder => 'per order',
    ServiceUnit.perM2 => 'per m²',
    ServiceUnit.perJam => 'per jam',
  };

  Widget _aktifBadge(bool aktif) {
    final label = aktif ? 'Aktif' : 'Nonaktif';
    final color =
        aktif ? AppColors.statusSuccess : AppColors.statusCancelled;
    final bg = aktif
        ? AppColors.statusSuccessBackground
        : AppColors.statusCancelledBackground;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
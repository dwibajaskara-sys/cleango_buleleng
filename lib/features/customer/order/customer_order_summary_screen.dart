import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/refresh_button.dart';
import '../../../models/service.dart';
import 'customer_order_form_data.dart';
import 'customer_order_summary_data.dart';
import '../provider/customer_order_summary_provider.dart';

class CustomerOrderSummaryScreen extends StatefulWidget {
  const CustomerOrderSummaryScreen({super.key, required this.submission});

  final OrderFormSubmission submission;

  @override
  State<CustomerOrderSummaryScreen> createState() =>
      _CustomerOrderSummaryScreenState();
}

class _CustomerOrderSummaryScreenState
    extends State<CustomerOrderSummaryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CustomerOrderSummaryProvider>().load(widget.submission);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerOrderSummaryProvider>();
    if (provider.state == CustomerOrderSummaryState.loading) {
      return const Scaffold(
        appBar: _SummaryAppBar(),
        body: LoadingState(message: 'Menghitung estimasi harga...'),
      );
    }
    if (provider.state == CustomerOrderSummaryState.error ||
        provider.summary == null) {
      return Scaffold(
        appBar: _SummaryAppBar(
          onRefresh: () => provider.load(widget.submission),
          isRefreshing: provider.state == CustomerOrderSummaryState.loading,
        ),
        body: ErrorState(
          message: provider.error == null
              ? 'Data estimasi harga tidak tersedia.'
              : 'Gagal menyiapkan ringkasan harga: ${provider.error}',
          onRetry: () => provider.load(widget.submission),
        ),
      );
    }
    return _LoadedCustomerOrderSummary(
      submission: widget.submission,
      summary: provider.summary!,
      provider: provider,
    );
  }
}

class _LoadedCustomerOrderSummary extends StatefulWidget {
  const _LoadedCustomerOrderSummary({
    required this.submission,
    required this.summary,
    required this.provider,
  });

  final OrderFormSubmission submission;
  final CustomerOrderPriceSummary summary;
  final CustomerOrderSummaryProvider provider;

  @override
  State<_LoadedCustomerOrderSummary> createState() =>
      _LoadedCustomerOrderSummaryState();
}

class _LoadedCustomerOrderSummaryState
    extends State<_LoadedCustomerOrderSummary> {
  OrderFormSubmission get submission => widget.submission;
  CustomerOrderPriceSummary get summary => widget.summary;
  CustomerOrderSummaryProvider get provider => widget.provider;

  Future<void> _confirmOrder() async {
    if (provider.isSubmitting) {
      return;
    }

    final confirmed = await AppDialog.show(
      context: context,
      title: 'Konfirmasi pesanan',
      message:
          'Estimasi layanan ${Formatters.rupiah(summary.estimasiHarga)}. '
          'Total maksimum termasuk biaya jarak '
          '${Formatters.rupiah(summary.totalMaksimal)}. '
          'Biaya jarak final dihitung setelah mitra menerima pesanan.',
      confirmLabel: 'Ya, buat pesanan',
    );
    if (!confirmed || !mounted) {
      return;
    }

    try {
      final result = await provider.submit(submission);
      if (!mounted) {
        return;
      }
      if (result.cleanupError != null) {
        AppSnackBar.showError(
          context,
          'Pesanan dibuat, tetapi draft atau foto lokal gagal dibersihkan: '
          '${result.cleanupError}',
        );
      }
      await Navigator.of(context).pushReplacementNamed<void, void>(
        AppRoutes.orderTimeline,
        arguments: result.order,
      );
    } catch (error) {
      if (mounted) {
        AppSnackBar.showError(context, 'Gagal membuat pesanan: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = submission.service;

    return Scaffold(
      appBar: _SummaryAppBar(
        onRefresh: () => provider.load(submission),
        isRefreshing: provider.state == CustomerOrderSummaryState.loading,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Periksa detail pesanan sebelum konfirmasi.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            _SummaryCard(
              title: 'Detail layanan',
              children: [
                _SummaryRow(label: 'Layanan', value: service.nama),
                _SummaryRow(
                  label: 'Tarif dasar',
                  value: Formatters.rupiah(service.tarifDasar),
                ),
                _SummaryRow(
                  label: 'Faktor layanan',
                  value: _factorLabel(service, submission.faktorSatuan),
                ),
                _SummaryRow(
                  label: 'Harga pokok',
                  value: Formatters.rupiah(summary.hargaPokok),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _SummaryCard(
              title: 'Add-on',
              children: [
                if (submission.addons.isEmpty)
                  const _SummaryRow(label: 'Add-on', value: 'Tidak ada')
                else ...[
                  for (final addon in submission.addons)
                    _SummaryRow(
                      label: addon.nama,
                      value: Formatters.rupiah(addon.harga),
                    ),
                  _SummaryRow(
                    label: 'Total add-on',
                    value: Formatters.rupiah(summary.totalAddon),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _SummaryCard(
              title: 'Estimasi biaya',
              children: [
                _SummaryRow(
                  label: 'Estimasi harga layanan',
                  value: Formatters.rupiah(summary.estimasiHarga),
                  isEmphasized: true,
                ),
                _SummaryRow(
                  label: 'Batas maksimum biaya jarak',
                  value: Formatters.rupiah(summary.biayaJarakMaks),
                ),
                const Divider(),
                _SummaryRow(
                  label: 'Total maksimal',
                  value: Formatters.rupiah(summary.totalMaksimal),
                  isEmphasized: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Biaya jarak final dihitung server setelah mitra menerima order, '
              'berdasarkan jarak garis lurus dari GPS mitra ke lokasi layanan. '
              'Batas maksimum di atas bukan biaya yang langsung dikenakan.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            _SummaryCard(
              title: 'Lokasi dan jadwal',
              children: [
                _SummaryRow(label: 'Alamat', value: submission.alamat),
                _SummaryRow(label: 'Kecamatan', value: submission.kecamatan),
                _SummaryRow(
                  label: 'Jadwal',
                  value: Formatters.dateTime(submission.jadwal),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AppButton(
            label: 'Konfirmasi pesanan',
            icon: Icons.check_circle_outline,
            fullWidth: true,
            isLoading: provider.isSubmitting,
            onPressed: provider.isSubmitting ? null : _confirmOrder,
          ),
        ),
      ),
    );
  }

  String _factorLabel(Service service, int factor) => switch (service.satuan) {
    ServiceUnit.perOrder => '1 layanan',
    ServiceUnit.perM2 => '$factor m²',
    ServiceUnit.perJam => '$factor jam',
  };
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            for (var index = 0; index < children.length; index++) ...[
              children[index],
              if (index < children.length - 1)
                const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isEmphasized = false,
  });

  final String label;
  final String value;
  final bool isEmphasized;

  @override
  Widget build(BuildContext context) {
    final style = isEmphasized
        ? Theme.of(context).textTheme.titleSmall
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: style)),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(value, textAlign: TextAlign.end, style: style),
        ),
      ],
    );
  }
}

class _SummaryAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _SummaryAppBar({this.onRefresh, this.isRefreshing = false});

  final VoidCallback? onRefresh;
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) => AppBar(
    title: const Text('Ringkasan Estimasi'),
    actions: [
      if (onRefresh != null)
        RefreshButton(onPressed: onRefresh!, isLoading: isRefreshing),
    ],
  );

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

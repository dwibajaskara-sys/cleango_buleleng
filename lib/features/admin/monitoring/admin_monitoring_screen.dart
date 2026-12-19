import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/refresh_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/complaint.dart';
import '../../../models/mitra_cancel_log.dart';
import '../../../models/order.dart';
import '../provider/admin_monitoring_provider.dart';
import '../widgets/admin_navigation_drawer.dart';

/// Screen 21 - Admin: Monitoring Transaksi & Komplain.
///
/// Tiga tab: Order, Komplain, Pembatalan Mitra.
/// Tanggapi komplain lewat dialog (pilih tindakan + input tanggapan wajib)
/// -> Provider -> Repository -> RPC tanggapi_komplain.
///
/// Screen TIDAK memanggil Supabase; semua lewat Provider.
class AdminMonitoringScreen extends StatefulWidget {
  const AdminMonitoringScreen({super.key});

  @override
  State<AdminMonitoringScreen> createState() => _AdminMonitoringScreenState();
}

class _AdminMonitoringScreenState extends State<AdminMonitoringScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminMonitoringProvider>().load();
    });
  }

  Future<void> _onRefresh() async {
    final provider = context.read<AdminMonitoringProvider>();
    await provider.refresh();
    if (!mounted) return;
    final err = provider.errorMessage;
    if (err != null) AppSnackBar.showError(context, err);
  }

  Future<void> _onTanggapi(Complaint complaint) async {
    final provider = context.read<AdminMonitoringProvider>();
    final result = await _promptTanggapi(complaint);
    if (result == null || !mounted) return;

    final ok = await provider.tanggapiKomplain(
      complaintId: complaint.id,
      tindakan: result.tindakan,
      tanggapan: result.tanggapan,
    );
    if (!mounted) return;
    if (ok) {
      AppSnackBar.showSuccess(context, 'Komplain ditanggapi.');
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal menanggapi komplain.',
      );
    }
  }

  Future<({ComplaintAction tindakan, String tanggapan})?> _promptTanggapi(
    Complaint complaint,
  ) async {
    final controller = TextEditingController();
    ComplaintAction? selected;
    String? validationError;
    return showDialog<({ComplaintAction tindakan, String tanggapan})>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Tanggapi Komplain'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Isi komplain:',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      complaint.isi,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Tindakan',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _actionChip(
                          context,
                          ComplaintAction.ditolak,
                          'Tolak',
                          selected,
                          (v) => setDialogState(() {
                            selected = v;
                            validationError = null;
                          }),
                        ),
                        _actionChip(
                          context,
                          ComplaintAction.peringatanMitra,
                          'Peringatan Mitra',
                          selected,
                          (v) => setDialogState(() {
                            selected = v;
                            validationError = null;
                          }),
                        ),
                        _actionChip(
                          context,
                          ComplaintAction.suspendMitra,
                          'Suspend Mitra',
                          selected,
                          (v) => setDialogState(() {
                            selected = v;
                            validationError = null;
                          }),
                        ),
                        _actionChip(
                          context,
                          ComplaintAction.koreksiHarga,
                          'Koreksi Harga',
                          selected,
                          (v) => setDialogState(() {
                            selected = v;
                            validationError = null;
                          }),
                        ),
                        _actionChip(
                          context,
                          ComplaintAction.dispute,
                          'Dispute',
                          selected,
                          (v) => setDialogState(() {
                            selected = v;
                            validationError = null;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Tanggapan (wajib)',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: controller,
                      maxLines: 4,
                      maxLength: 500,
                      onChanged: (_) =>
                          setDialogState(() => validationError = null),
                      decoration: const InputDecoration(
                        hintText: 'Tulis tanggapan untuk pelanggan...',
                      ),
                    ),
                    if (validationError != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        validationError!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(null),
                  child: const Text('Batal'),
                ),
                AppButton(
                  label: 'Kirim',
                  onPressed: () {
                    final action = selected;
                    final text = controller.text.trim();
                    if (action == null) {
                      setDialogState(
                        () =>
                            validationError = 'Pilih tindakan terlebih dahulu.',
                      );
                      return;
                    }
                    if (Validators.requiredField(text) != null) {
                      setDialogState(
                        () => validationError = 'Tanggapan wajib diisi.',
                      );
                      return;
                    }
                    Navigator.of(dialogContext)
                        .pop((tindakan: action, tanggapan: text));
                  },
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(controller.dispose);
  }

  Widget _actionChip(
    BuildContext context,
    ComplaintAction value,
    String label,
    ComplaintAction? selected,
    ValueChanged<ComplaintAction> onSelected,
  ) {
    final active = selected == value;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => onSelected(value),
      selectedColor: AppColors.primaryAction.withValues(alpha: 0.12),
      side: BorderSide(
        color: active ? AppColors.primaryAction : AppColors.divider,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminMonitoringProvider>();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Monitoring & Komplain'),
          actions: [
            RefreshButton(
              onPressed: _onRefresh,
              isLoading: provider.isRefreshing,
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Order'),
              Tab(text: 'Komplain'),
              Tab(text: 'Pembatalan'),
            ],
          ),
        ),
        drawer: const AdminNavigationDrawer(
          currentRoute: AppRoutes.adminMonitoring,
        ),
        body: SafeArea(child: _buildBody(provider)),
      ),
    );
  }

  Widget _buildBody(AdminMonitoringProvider provider) {
    if (provider.state == AdminMonitoringViewState.loading) {
      return const LoadingState(message: 'Memuat data monitoring...');
    }
    if (provider.state == AdminMonitoringViewState.error) {
      return ErrorState(
        message:
            provider.errorMessage ??
            'Gagal memuat data monitoring. Periksa koneksi Anda.',
        onRetry: () => context.read<AdminMonitoringProvider>().load(),
      );
    }
    return TabBarView(
      children: [
        _buildOrderTab(provider),
        _buildComplaintTab(provider),
        _buildCancelLogTab(provider),
      ],
    );
  }

  // =====================================================================
  // TAB ORDER
  // =====================================================================
  Widget _buildOrderTab(AdminMonitoringProvider provider) {
    final orders = provider.orders;
    return Column(
      children: [
        _orderFilterRow(provider),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _onRefresh,
            child: orders.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      AspectRatio(
                        aspectRatio: 1.2,
                        child: EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'Tidak Ada Order',
                          message: 'Belum ada order untuk filter ini.',
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) => _orderCard(orders[index]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _orderFilterRow(AdminMonitoringProvider provider) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          _filterChip<AdminOrderFilter>(
            context,
            provider.orderFilter,
            AdminOrderFilter.semua,
            'Semua',
            (f) => provider.setOrderFilter(f),
          ),
          const SizedBox(width: AppSpacing.sm),
          _filterChip<AdminOrderFilter>(
            context,
            provider.orderFilter,
            AdminOrderFilter.menungguMitra,
            'Menunggu',
            (f) => provider.setOrderFilter(f),
          ),
          const SizedBox(width: AppSpacing.sm),
          _filterChip<AdminOrderFilter>(
            context,
            provider.orderFilter,
            AdminOrderFilter.diambilMitra,
            'Diambil',
            (f) => provider.setOrderFilter(f),
          ),
          const SizedBox(width: AppSpacing.sm),
          _filterChip<AdminOrderFilter>(
            context,
            provider.orderFilter,
            AdminOrderFilter.dikerjakan,
            'Dikerjakan',
            (f) => provider.setOrderFilter(f),
          ),
          const SizedBox(width: AppSpacing.sm),
          _filterChip<AdminOrderFilter>(
            context,
            provider.orderFilter,
            AdminOrderFilter.menungguPembayaran,
            'Menunggu Bayar',
            (f) => provider.setOrderFilter(f),
          ),
          const SizedBox(width: AppSpacing.sm),
          _filterChip<AdminOrderFilter>(
            context,
            provider.orderFilter,
            AdminOrderFilter.selesai,
            'Selesai',
            (f) => provider.setOrderFilter(f),
          ),
          const SizedBox(width: AppSpacing.sm),
          _filterChip<AdminOrderFilter>(
            context,
            provider.orderFilter,
            AdminOrderFilter.dispute,
            'Dispute',
            (f) => provider.setOrderFilter(f),
          ),
        ],
      ),
    );
  }

  Widget _orderCard(Order order) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => _showOrderDetail(order),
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
                Formatters.rupiah(order.hargaFinal),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${order.kecamatan} · ${Formatters.dateTime(order.createdAt)}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showOrderDetail(Order order) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              order.kodeOrder,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(status: order.status),
            ),
            const SizedBox(height: AppSpacing.lg),
            _orderDetailRow('Alamat', order.alamat),
            _orderDetailRow('Kecamatan', order.kecamatan),
            _orderDetailRow('Jadwal', Formatters.dateTime(order.jadwal)),
            _orderDetailRow('Dibuat', Formatters.dateTime(order.createdAt)),
            if (order.catatan != null && order.catatan!.trim().isNotEmpty)
              _orderDetailRow('Catatan', order.catatan!),
            const Divider(height: AppSpacing.xl),
            _orderDetailRow('Estimasi', Formatters.rupiah(order.estimasiHarga)),
            _orderDetailRow('Biaya jarak', Formatters.rupiah(order.biayaJarak)),
            _orderDetailRow(
              'Biaya tambahan',
              Formatters.rupiah(order.biayaTambahan),
            ),
            _orderDetailRow(
              'Persetujuan biaya',
              order.persetujuanBiaya.toJson(),
            ),
            _orderDetailRow('Total', Formatters.rupiah(order.hargaFinal)),
          ],
        ),
      ),
    ),
  );

  Widget _orderDetailRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ],
    ),
  );

  // =====================================================================
  // TAB KOMPLAIN
  // =====================================================================
  Widget _buildComplaintTab(AdminMonitoringProvider provider) {
    final complaints = provider.complaints;
    return Column(
      children: [
        _complaintFilterRow(provider),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _onRefresh,
            child: complaints.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      AspectRatio(
                        aspectRatio: 1.2,
                        child: EmptyState(
                          icon: Icons.report_problem_outlined,
                          title: 'Tidak Ada Komplain',
                          message: 'Belum ada komplain untuk filter ini.',
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: complaints.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) =>
                        _complaintCard(provider, complaints[index]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _complaintFilterRow(AdminMonitoringProvider provider) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          _countFilterChip(
            context,
            provider.complaintFilter == AdminComplaintFilter.semua,
            'Semua',
            provider.countComplaintsFor(AdminComplaintFilter.semua),
            () => provider.setComplaintFilter(AdminComplaintFilter.semua),
          ),
          const SizedBox(width: AppSpacing.sm),
          _countFilterChip(
            context,
            provider.complaintFilter == AdminComplaintFilter.open,
            'Open',
            provider.countComplaintsFor(AdminComplaintFilter.open),
            () => provider.setComplaintFilter(AdminComplaintFilter.open),
          ),
          const SizedBox(width: AppSpacing.sm),
          _countFilterChip(
            context,
            provider.complaintFilter == AdminComplaintFilter.diproses,
            'Diproses',
            provider.countComplaintsFor(AdminComplaintFilter.diproses),
            () => provider.setComplaintFilter(AdminComplaintFilter.diproses),
          ),
          const SizedBox(width: AppSpacing.sm),
          _countFilterChip(
            context,
            provider.complaintFilter == AdminComplaintFilter.selesai,
            'Selesai',
            provider.countComplaintsFor(AdminComplaintFilter.selesai),
            () => provider.setComplaintFilter(AdminComplaintFilter.selesai),
          ),
        ],
      ),
    );
  }

  Widget _complaintCard(AdminMonitoringProvider provider, Complaint complaint) {
    final pelaporNama =
        provider.profileNamaById[complaint.pelaporId] ?? 'Pengguna';
    final kodeOrder =
        provider.orderKodeById[complaint.orderId] ?? complaint.orderId;
    final isProcessing = provider.processingComplaintId == complaint.id;
    final canRespond = complaint.status != ComplaintStatus.selesai;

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
                _complaintStatusBadge(complaint.status),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pelapor: $pelaporNama · ${Formatters.dateTime(complaint.createdAt)}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(complaint.isi, style: Theme.of(context).textTheme.bodyMedium),
            if (complaint.tindakanAdmin != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                'Tindakan: ${_actionLabel(complaint.tindakanAdmin!)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (complaint.tanggapanAdmin != null &&
                complaint.tanggapanAdmin!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Tanggapan: ${complaint.tanggapanAdmin}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (canRespond) ...[
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Tanggapi',
                icon: Icons.reply_outlined,
                onPressed: isProcessing ? null : () => _onTanggapi(complaint),
                isLoading: isProcessing,
                fullWidth: true,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _complaintStatusBadge(ComplaintStatus status) {
    final (label, color, bg) = switch (status) {
      ComplaintStatus.open => (
        'Open',
        AppColors.statusWaiting,
        AppColors.statusWaitingBackground,
      ),
      ComplaintStatus.diproses => (
        'Diproses',
        AppColors.statusActive,
        AppColors.statusActiveBackground,
      ),
      ComplaintStatus.selesai => (
        'Selesai',
        AppColors.statusSuccess,
        AppColors.statusSuccessBackground,
      ),
    };
    return _badge(label, color, bg);
  }

  String _actionLabel(ComplaintAction action) => switch (action) {
    ComplaintAction.ditolak => 'Ditolak',
    ComplaintAction.peringatanMitra => 'Peringatan Mitra',
    ComplaintAction.suspendMitra => 'Suspend Mitra',
    ComplaintAction.koreksiHarga => 'Koreksi Harga',
    ComplaintAction.dispute => 'Dispute',
  };

  // =====================================================================
  // TAB PEMBATALAN MITRA
  // =====================================================================
  Widget _buildCancelLogTab(AdminMonitoringProvider provider) {
    final logs = provider.cancelLogs;
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: logs.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                AspectRatio(
                  aspectRatio: 1.2,
                  child: EmptyState(
                    icon: Icons.cancel_outlined,
                    title: 'Tidak Ada Pembatalan',
                    message: 'Belum ada catatan pembatalan mitra.',
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: logs.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) =>
                  _cancelLogCard(provider, logs[index]),
            ),
    );
  }

  Widget _cancelLogCard(AdminMonitoringProvider provider, MitraCancelLog log) {
    final mitraNama = provider.profileNamaById[log.mitraId] ?? 'Mitra';
    final kodeOrder = provider.orderKodeById[log.orderId] ?? log.orderId;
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
                _badge(
                  'Dibatalkan Mitra',
                  AppColors.statusCancelled,
                  AppColors.statusCancelledBackground,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Mitra: $mitraNama · ${Formatters.dateTime(log.createdAt)}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Alasan: ${log.alasan}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // Komponen kecil
  // =====================================================================
  Widget _filterChip<T>(
    BuildContext context,
    T current,
    T value,
    String label,
    ValueChanged<T> onSelected,
  ) {
    final active = current == value;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => onSelected(value),
      selectedColor: AppColors.primaryAction.withValues(alpha: 0.12),
      side: BorderSide(
        color: active ? AppColors.primaryAction : AppColors.divider,
      ),
    );
  }

  Widget _countFilterChip(
    BuildContext context,
    bool active,
    String label,
    int count,
    VoidCallback onTap,
  ) {
    return ChoiceChip(
      label: Text('$label ($count)'),
      selected: active,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primaryAction.withValues(alpha: 0.12),
      side: BorderSide(
        color: active ? AppColors.primaryAction : AppColors.divider,
      ),
    );
  }

  Widget _badge(String label, Color color, Color bg) {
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
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

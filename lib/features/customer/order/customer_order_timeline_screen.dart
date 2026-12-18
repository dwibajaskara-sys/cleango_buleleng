import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/complaint.dart';
import '../../../models/mitra_public.dart';
import '../../../models/order.dart';
import '../../../models/order_status_history.dart';
import 'customer_order_timeline_data.dart';

class CustomerOrderTimelineScreen extends StatefulWidget {
  const CustomerOrderTimelineScreen({
    super.key,
    required this.order,
    required this.dataSource,
  });

  final Order order;
  final CustomerOrderTimelineDataSource dataSource;

  @override
  State<CustomerOrderTimelineScreen> createState() =>
      _CustomerOrderTimelineScreenState();
}

class _CustomerOrderTimelineScreenState
    extends State<CustomerOrderTimelineScreen> {
  static const _pollingInterval = Duration(seconds: 30);

  CustomerOrderTimelineData? _timeline;
  Timer? _pollTimer;
  Object? _loadError;
  bool _isLoading = true;
  bool _isFetching = false;
  bool _isActing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadTimeline());
    _pollTimer = Timer.periodic(_pollingInterval, (_) {
      if (!_isFetching && !_isActing) {
        unawaited(_loadTimeline());
      }
    });
  }

  @override
  void didUpdateWidget(covariant CustomerOrderTimelineScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id) {
      _timeline = null;
      _isLoading = true;
      unawaited(_loadTimeline());
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTimeline() async {
    if (_isFetching || _isActing) {
      return;
    }
    _isFetching = true;
    if (mounted) {
      setState(() {
        _isLoading = _timeline == null;
        _loadError = null;
      });
    }

    try {
      final timeline = await widget.dataSource.loadTimeline(widget.order.id);
      if (mounted) {
        setState(() {
          _timeline = timeline;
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
    }
  }

  Future<void> _performAction(
    Future<void> Function() action, {
    required String successMessage,
  }) async {
    if (_isActing) {
      return;
    }
    setState(() => _isActing = true);
    try {
      await action();
      if (mounted) {
        AppSnackBar.showSuccess(context, successMessage);
      }
    } catch (error) {
      if (mounted) {
        AppSnackBar.showError(context, 'Gagal memproses pesanan: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isActing = false);
      }
    }
    if (mounted) {
      await _loadTimeline();
    }
  }

  Future<void> _cancelOrder() async {
    final confirmed = await AppDialog.show(
      context: context,
      title: 'Batalkan pesanan?',
      message:
          'Pesanan hanya dapat dibatalkan selama belum diambil oleh mitra.',
      cancelLabel: 'Kembali',
      confirmLabel: 'Ya, batalkan',
      isDanger: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    await _performAction(
      () => widget.dataSource.cancelOrder(widget.order.id),
      successMessage: 'Pesanan berhasil dibatalkan.',
    );
  }

  Future<void> _decideAdditionalFee() async {
    final timeline = _timeline;
    if (timeline == null) {
      return;
    }
    final decision = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Persetujuan biaya tambahan'),
        content: Text(
          'Biaya tambahan ${Formatters.rupiah(timeline.order.biayaTambahan)}.'
          '${timeline.order.alasanBiaya == null ? '' : '\n\nAlasan: ${timeline.order.alasanBiaya}'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(null),
            child: const Text('Kembali'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Tolak'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
    if (decision == null || !mounted) {
      return;
    }
    await _performAction(
      () => widget.dataSource.decideAdditionalFee(
        timeline.order.id,
        approve: decision,
      ),
      successMessage: decision
          ? 'Biaya tambahan disetujui.'
          : 'Biaya tambahan ditolak.',
    );
  }

  Future<void> _submitComplaint() async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final content = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ajukan komplain'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Jelaskan kendala',
              alignLabelWithHint: true,
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Isi komplain tidak boleh kosong.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(controller.text.trim());
              }
            },
            child: const Text('Kirim komplain'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (content == null || !mounted) {
      return;
    }
    await _performAction(
      () => widget.dataSource.submitComplaint(widget.order.id, content),
      successMessage: 'Komplain berhasil diajukan.',
    );
  }

  Future<void> _openPayment() async {
    final timeline = _timeline;
    if (timeline == null) {
      return;
    }
    await Navigator.of(context)
        .pushNamed<void>(AppRoutes.payment, arguments: timeline.order);
    if (mounted) {
      await _loadTimeline();
    }
  }

  Future<void> _openRating() async {
    final timeline = _timeline;
    if (timeline == null) {
      return;
    }
    await Navigator.of(context)
        .pushNamed<void>(AppRoutes.rating, arguments: timeline.order);
    if (mounted) {
      await _loadTimeline();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _timeline == null) {
      return const Scaffold(
        appBar: _TimelineAppBar(),
        body: LoadingState(message: 'Memuat timeline pesanan...'),
      );
    }
    if (_timeline == null) {
      return Scaffold(
        appBar: const _TimelineAppBar(),
        body: ErrorState(
          message: 'Gagal memuat timeline pesanan: $_loadError',
          onRetry: () => unawaited(_loadTimeline()),
        ),
      );
    }

    final timeline = _timeline!;
    return Scaffold(
      appBar: _TimelineAppBar(
        title: 'Pesanan ${timeline.order.kodeOrder}',
        onRefresh: _isFetching ? null : () => unawaited(_loadTimeline()),
      ),
      body: RefreshIndicator(
        onRefresh: _loadTimeline,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            if (_loadError != null) ...[
              _RefreshError(
                error: _loadError!,
                onRetry: () => unawaited(_loadTimeline()),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            _OrderSummaryCard(order: timeline.order),
            const SizedBox(height: AppSpacing.md),
            _StatusHistoryCard(history: timeline.history),
            const SizedBox(height: AppSpacing.md),
            _MitraCard(mitra: timeline.mitra),
            if (timeline.canDecideAdditionalFee) ...[
              const SizedBox(height: AppSpacing.md),
              _AdditionalFeeCard(
                order: timeline.order,
                isActing: _isActing,
                onDecide: _decideAdditionalFee,
              ),
            ],
            if (timeline.complaints.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              _ComplaintsCard(complaints: timeline.complaints),
            ],
            const SizedBox(height: AppSpacing.md),
            _CustomerActions(
              timeline: timeline,
              isActing: _isActing,
              onCancel: _cancelOrder,
              onSubmitComplaint: _submitComplaint,
              onOpenPayment: _openPayment,
              onOpenRating: _openRating,
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _TimelineAppBar({this.title = 'Timeline Pesanan', this.onRefresh});

  final String title;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) => AppBar(
    title: Text(title),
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

class _RefreshError extends StatelessWidget {
  const _RefreshError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.errorContainer,
    child: ListTile(
      leading: Icon(
        Icons.error_outline,
        color: Theme.of(context).colorScheme.onErrorContainer,
      ),
      title: Text('Gagal memperbarui timeline: $error'),
      trailing: IconButton(
        tooltip: 'Coba lagi',
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
      ),
    ),
  );
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.kodeOrder,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusBadge(status: order.status),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _DetailRow(label: 'Jadwal', value: Formatters.dateTime(order.jadwal)),
          _DetailRow(label: 'Alamat', value: order.alamat),
          _DetailRow(label: 'Kecamatan', value: order.kecamatan),
          _DetailRow(
            label: 'Dibuat',
            value: Formatters.dateTime(order.createdAt),
          ),
          _DetailRow(
            label: 'Estimasi harga',
            value: Formatters.rupiah(order.estimasiHarga),
          ),
        ],
      ),
    ),
  );
}

class _StatusHistoryCard extends StatelessWidget {
  const _StatusHistoryCard({required this.history});

  final List<OrderStatusHistory> history;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Riwayat status',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          if (history.isEmpty)
            const Text('Riwayat status belum tersedia.')
          else
            for (final item in history) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.circle, size: AppSpacing.sm),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusBadge(status: item.status),
                        const SizedBox(height: AppSpacing.xs),
                        Text(Formatters.dateTime(item.createdAt)),
                        if (item.catatan != null &&
                            item.catatan!.trim().isNotEmpty)
                          Text(item.catatan!),
                      ],
                    ),
                  ),
                ],
              ),
              if (item != history.last)
                const Padding(
                  padding: EdgeInsets.only(
                    left: AppSpacing.xs,
                    top: AppSpacing.xs,
                    bottom: AppSpacing.xs,
                  ),
                  child: SizedBox(
                    height: AppSpacing.lg,
                    child: VerticalDivider(width: 1),
                  ),
                ),
            ],
        ],
      ),
    ),
  );
}

class _MitraCard extends StatelessWidget {
  const _MitraCard({required this.mitra});

  final MitraPublic? mitra;

  @override
  Widget build(BuildContext context) {
    final mitra = this.mitra;
    if (mitra == null) {
      return const SizedBox.shrink();
    }
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text(mitra.nama),
        subtitle: Text(
          mitra.ratingRata > 0
              ? 'Rating mitra: ${mitra.ratingRata.toStringAsFixed(1)}'
              : 'Mitra CleanGo',
        ),
        trailing: const Icon(Icons.verified_outlined),
      ),
    );
  }
}

class _AdditionalFeeCard extends StatelessWidget {
  const _AdditionalFeeCard({
    required this.order,
    required this.isActing,
    required this.onDecide,
  });

  final Order order;
  final bool isActing;
  final VoidCallback onDecide;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Persetujuan biaya tambahan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(Formatters.rupiah(order.biayaTambahan)),
          if (order.alasanBiaya != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text('Alasan: ${order.alasanBiaya}'),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Tolak',
                  variant: AppButtonVariant.secondary,
                  onPressed: isActing ? null : onDecide,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: 'Setujui',
                  onPressed: isActing ? null : onDecide,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ComplaintsCard extends StatelessWidget {
  const _ComplaintsCard({required this.complaints});

  final List<Complaint> complaints;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Komplain diajukan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final complaint in complaints) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(complaint.isi),
            Text(
              '${_complaintStatusLabel(complaint.status)} · '
              '${Formatters.dateTime(complaint.createdAt)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    ),
  );
}

class _CustomerActions extends StatelessWidget {
  const _CustomerActions({
    required this.timeline,
    required this.isActing,
    required this.onCancel,
    required this.onSubmitComplaint,
    required this.onOpenPayment,
    required this.onOpenRating,
  });

  final CustomerOrderTimelineData timeline;
  final bool isActing;
  final VoidCallback onCancel;
  final VoidCallback onSubmitComplaint;
  final VoidCallback onOpenPayment;
  final VoidCallback onOpenRating;

  @override
  Widget build(BuildContext context) {
    final order = timeline.order;
    final actions = <Widget>[];
    if (order.status == OrderStatus.menungguPembayaran) {
      actions.add(
        AppButton(
          label: 'Lanjutkan pembayaran',
          icon: Icons.payment,
          fullWidth: true,
          onPressed: onOpenPayment,
        ),
      );
    }
    if (timeline.canRate) {
      actions.add(
        AppButton(
          label: 'Beri rating mitra',
          icon: Icons.star_outline,
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: onOpenRating,
        ),
      );
    }
    if (timeline.canSubmitComplaint) {
      actions.add(
        AppButton(
          label: 'Ajukan komplain',
          icon: Icons.report_gmailerrorred_outlined,
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: isActing ? null : onSubmitComplaint,
        ),
      );
    }
    if (timeline.canCancel) {
      actions.add(
        AppButton(
          label: 'Batalkan pesanan',
          icon: Icons.cancel_outlined,
          variant: AppButtonVariant.danger,
          fullWidth: true,
          onPressed: isActing ? null : onCancel,
        ),
      );
    }

    if (actions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tindakan', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            for (var index = 0; index < actions.length; index++) ...[
              actions[index],
              if (index < actions.length - 1)
                const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

String _complaintStatusLabel(ComplaintStatus status) => switch (status) {
  ComplaintStatus.open => 'Menunggu ditinjau',
  ComplaintStatus.diproses => 'Sedang diproses',
  ComplaintStatus.selesai => 'Selesai',
};

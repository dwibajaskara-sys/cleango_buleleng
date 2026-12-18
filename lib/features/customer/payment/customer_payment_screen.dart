import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/mitra_public.dart';
import '../../../models/order.dart';
import '../../../models/payment.dart';
import 'customer_payment_data.dart';
import 'customer_payment_proof_picker.dart';

class CustomerPaymentScreen extends StatefulWidget {
  const CustomerPaymentScreen({
    super.key,
    required this.order,
    required this.dataSource,
    required this.proofPicker,
  });

  final Order order;
  final CustomerPaymentDataSource dataSource;
  final CustomerPaymentProofPicker proofPicker;

  @override
  State<CustomerPaymentScreen> createState() => _CustomerPaymentScreenState();
}

class _CustomerPaymentScreenState extends State<CustomerPaymentScreen> {
  CustomerPaymentData? _paymentData;
  String? _proofPath;
  PaymentMethod _method = PaymentMethod.cod;
  Object? _loadError;
  bool _isLoading = true;
  bool _isFetching = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPayment());
  }

  Future<void> _loadPayment() async {
    if (_isFetching || _isSubmitting) {
      return;
    }
    _isFetching = true;
    if (mounted) {
      setState(() {
        _isLoading = _paymentData == null;
        _loadError = null;
      });
    }

    try {
      final paymentData = await widget.dataSource.loadPayment(widget.order.id);
      if (mounted) {
        setState(() {
          _paymentData = paymentData;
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

  Future<void> _selectProof() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) {
      return;
    }

    try {
      final path = await widget.proofPicker.pickImage(source);
      if (path != null && mounted) {
        setState(() => _proofPath = path);
      }
    } catch (error) {
      if (mounted) {
        AppSnackBar.showError(context, 'Gagal memilih bukti transfer: $error');
      }
    }
  }

  Future<void> _submitPayment() async {
    final data = _paymentData;
    if (data == null || _isSubmitting) {
      return;
    }
    if (!data.canSubmitPayment) {
      AppSnackBar.showError(
        context,
        'Pembayaran tidak tersedia untuk order ini.',
      );
      return;
    }
    if (_method == PaymentMethod.transfer && !data.canTransfer) {
      AppSnackBar.showError(
        context,
        'Informasi rekening mitra belum tersedia.',
      );
      return;
    }
    if (_method == PaymentMethod.transfer && _proofPath == null) {
      AppSnackBar.showError(context, 'Pilih bukti transfer terlebih dahulu.');
      return;
    }

    final confirmed = await AppDialog.show(
      context: context,
      title: 'Konfirmasi pembayaran',
      message: _method == PaymentMethod.cod
          ? 'Konfirmasi pembayaran COD sebesar '
                '${Formatters.rupiah(data.order.hargaFinal)}? Mitra akan '
                'memverifikasi pembayaran setelah layanan selesai.'
          : 'Kirim bukti transfer untuk pembayaran sebesar '
                '${Formatters.rupiah(data.order.hargaFinal)}?',
      cancelLabel: 'Kembali',
      confirmLabel: 'Kirim pembayaran',
    );
    if (!confirmed || !mounted) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await widget.dataSource.submitPayment(
        data.order,
        method: _method,
        proofPath: _method == PaymentMethod.transfer ? _proofPath : null,
      );
      if (!mounted) {
        return;
      }
      setState(() => _proofPath = null);
      AppSnackBar.showSuccess(
        context,
        'Pembayaran berhasil dikirim dan menunggu verifikasi mitra.',
      );
    } catch (error) {
      if (mounted) {
        AppSnackBar.showError(context, 'Gagal mengirim pembayaran: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
    if (mounted) {
      await _loadPayment();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _paymentData == null) {
      return const Scaffold(
        appBar: _PaymentAppBar(),
        body: LoadingState(message: 'Memuat informasi pembayaran...'),
      );
    }
    if (_paymentData == null) {
      return Scaffold(
        appBar: const _PaymentAppBar(),
        body: ErrorState(
          message: 'Gagal memuat informasi pembayaran: $_loadError',
          onRetry: () => unawaited(_loadPayment()),
        ),
      );
    }

    final data = _paymentData!;
    return Scaffold(
      appBar: _PaymentAppBar(
        onRefresh: _isFetching ? null : () => unawaited(_loadPayment()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _OrderPaymentSummary(order: data.order),
          if (data.latestPayment != null) ...[
            const SizedBox(height: AppSpacing.md),
            _ExistingPaymentCard(payment: data.latestPayment!),
          ],
          if (_loadError != null) ...[
            const SizedBox(height: AppSpacing.md),
            _RefreshError(
              error: _loadError!,
              onRetry: () => unawaited(_loadPayment()),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (data.canSubmitPayment)
            _PaymentForm(
              data: data,
              method: _method,
              proofPath: _proofPath,
              isSubmitting: _isSubmitting,
              onMethodChanged: (method) {
                if (method == PaymentMethod.cod || data.canTransfer) {
                  setState(() => _method = method);
                }
              },
              onSelectProof: _selectProof,
              onSubmit: _submitPayment,
            )
          else
            _PaymentUnavailable(order: data.order),
        ],
      ),
    );
  }
}

class _PaymentAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _PaymentAppBar({this.onRefresh});

  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) => AppBar(
    title: const Text('Pembayaran'),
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

class _OrderPaymentSummary extends StatelessWidget {
  const _OrderPaymentSummary({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) => Card(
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
                  order.kodeOrder,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusBadge(status: order.status),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Total pembayaran',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            Formatters.rupiah(order.hargaFinal),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ],
      ),
    ),
  );
}

class _ExistingPaymentCard extends StatelessWidget {
  const _ExistingPaymentCard({required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context) {
    final status = switch (payment.status) {
      PaymentStatus.menungguVerifikasi => 'Menunggu verifikasi mitra',
      PaymentStatus.lunas => 'Pembayaran lunas',
      PaymentStatus.ditolak => 'Pembayaran ditolak',
    };
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(status, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${_paymentMethodLabel(payment.metode)} · '
              '${Formatters.rupiah(payment.nominal)}',
            ),
            if (payment.alasanTolak != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text('Alasan penolakan: ${payment.alasanTolak}'),
            ],
          ],
        ),
      ),
    );
  }
}

class _PaymentForm extends StatelessWidget {
  const _PaymentForm({
    required this.data,
    required this.method,
    required this.proofPath,
    required this.isSubmitting,
    required this.onMethodChanged,
    required this.onSelectProof,
    required this.onSubmit,
  });

  final CustomerPaymentData data;
  final PaymentMethod method;
  final String? proofPath;
  final bool isSubmitting;
  final ValueChanged<PaymentMethod> onMethodChanged;
  final VoidCallback onSelectProof;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pilih metode pembayaran',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              ChoiceChip(
                label: const Text('COD'),
                selected: method == PaymentMethod.cod,
                onSelected: (selected) {
                  if (selected) {
                    onMethodChanged(PaymentMethod.cod);
                  }
                },
              ),
              ChoiceChip(
                label: const Text('Transfer'),
                selected: method == PaymentMethod.transfer,
                onSelected: data.canTransfer
                    ? (selected) {
                        if (selected) {
                          onMethodChanged(PaymentMethod.transfer);
                        }
                      }
                    : null,
              ),
            ],
          ),
          if (!data.canTransfer) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Transfer belum tersedia karena informasi rekening mitra belum '
              'lengkap. Silakan pilih COD.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (method == PaymentMethod.transfer) ...[
            const SizedBox(height: AppSpacing.md),
            _BankAccountCard(mitra: data.mitra),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: isSubmitting ? null : onSelectProof,
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(
                proofPath == null
                    ? 'Pilih bukti transfer'
                    : 'Ganti bukti transfer',
              ),
            ),
            if (proofPath != null) ...[
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Image.file(
                  File(proofPath!),
                  height: 200,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Text(
                    'Pratinjau bukti tidak tersedia; file akan tetap divalidasi '
                    'saat dikirim.',
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            method == PaymentMethod.cod
                ? 'Pembayaran COD akan diverifikasi mitra setelah layanan selesai.'
                : 'Unggah foto bukti transfer. Format JPG, PNG, atau WEBP; '
                      'maksimal 5 MB.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: method == PaymentMethod.cod
                ? 'Kirim pembayaran COD'
                : 'Kirim bukti transfer',
            icon: Icons.check_circle_outline,
            fullWidth: true,
            isLoading: isSubmitting,
            onPressed: isSubmitting ? null : onSubmit,
          ),
        ],
      ),
    ),
  );
}

class _BankAccountCard extends StatelessWidget {
  const _BankAccountCard({required this.mitra});

  final MitraPublic? mitra;

  @override
  Widget build(BuildContext context) {
    final mitra = this.mitra;
    final bank = mitra?.rekeningBank?.trim();
    final accountNumber = mitra?.rekeningNo?.trim();
    final accountName = mitra?.rekeningNama?.trim();
    if (bank == null ||
        bank.isEmpty ||
        accountNumber == null ||
        accountNumber.isEmpty ||
        accountName == null ||
        accountName.isEmpty) {
      return const Text('Informasi rekening mitra belum tersedia.');
    }
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rekening tujuan',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('$bank · $accountNumber'),
            Text('Atas nama $accountName'),
          ],
        ),
      ),
    );
  }
}

class _PaymentUnavailable extends StatelessWidget {
  const _PaymentUnavailable({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final message = switch (order.status) {
      OrderStatus.selesai =>
        'Pesanan ini sudah selesai dan tidak memerlukan pembayaran lagi.',
      OrderStatus.menungguPembayaran =>
        'Pembayaran sudah dikirim dan sedang menunggu verifikasi.',
      _ => 'Pembayaran belum tersedia untuk status pesanan ini.',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}

class _RefreshError extends StatelessWidget {
  const _RefreshError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.errorContainer,
    child: ListTile(
      title: Text('Gagal memperbarui pembayaran: $error'),
      trailing: IconButton(
        tooltip: 'Coba lagi',
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
      ),
    ),
  );
}

String _paymentMethodLabel(PaymentMethod method) => switch (method) {
  PaymentMethod.cod => 'COD',
  PaymentMethod.transfer => 'Transfer',
};

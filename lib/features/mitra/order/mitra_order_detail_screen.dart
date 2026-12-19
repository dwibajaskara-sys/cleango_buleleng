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
import '../../../core/widgets/status_badge.dart';
import '../../../models/order.dart';
import '../../../models/order_public.dart';
import '../../../models/payment.dart';
import '../../customer/provider/customer_payment_provider.dart';
import '../provider/mitra_order_detail_provider.dart';
import 'mitra_location_service.dart';
import 'mitra_payment_proof_card.dart';

/// Screen 15 - Detail Order Mitra.
///
/// Menerima argumen route:
/// - [OrderPublic] -> mode A (order belum diambil; tombol "Ambil Order")
/// - [Order]       -> mode B (order sudah milik mitra; aksi status)
///
/// Screen TIDAK memanggil Supabase; semua lewat Provider.
class MitraOrderDetailScreen extends StatefulWidget {
  const MitraOrderDetailScreen({super.key});

  @override
  State<MitraOrderDetailScreen> createState() => _MitraOrderDetailScreenState();
}

class _MitraOrderDetailScreenState extends State<MitraOrderDetailScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    final provider = context.read<MitraOrderDetailProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (args is OrderPublic) {
        provider.loadFromPublic(args);
      } else if (args is Order) {
        provider.loadFromOrder(args);
      }
    });
  }

  Future<void> _onRefresh() async {
    final provider = context.read<MitraOrderDetailProvider>();
    await provider.refresh();
    if (!mounted) return;
    final err = provider.errorMessage;
    if (err != null) AppSnackBar.showError(context, err);
  }

  Future<void> _onAmbilOrder() async {
    final provider = context.read<MitraOrderDetailProvider>();
    final ok = await provider.ambilOrder();
    if (!mounted) return;
    if (ok) {
      AppSnackBar.showSuccess(context, 'Order berhasil diambil.');
    } else {
      final err = provider.errorMessage ?? 'Gagal mengambil order.';
      if (err.contains('lokasi') || err.contains('GPS')) {
        await _showLocationDialog(err);
      } else {
        AppSnackBar.showError(context, err);
      }
    }
  }

  Future<void> _onMulaiJalan() async {
    final provider = context.read<MitraOrderDetailProvider>();
    final ok = await provider.mulaiJalan();
    if (!mounted) return;
    if (ok) {
      AppSnackBar.showSuccess(context, 'Status: menuju lokasi.');
    } else {
      final err = provider.errorMessage ?? 'Gagal mengubah status.';
      if (err.contains('lokasi') || err.contains('GPS')) {
        await _showLocationDialog(err);
      } else {
        AppSnackBar.showError(context, err);
      }
    }
  }

  Future<void> _onMulaiKerja() async {
    final provider = context.read<MitraOrderDetailProvider>();
    final ok = await provider.mulaiKerja();
    if (!mounted) return;
    if (ok) {
      AppSnackBar.showSuccess(context, 'Status: mulai dikerjakan.');
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal mengubah status.',
      );
    }
  }

  Future<void> _onTandaiSelesai() async {
    final provider = context.read<MitraOrderDetailProvider>();
    final ok = await provider.tandaiSelesai();
    if (!mounted) return;
    if (ok) {
      AppSnackBar.showSuccess(
        context,
        'Pekerjaan selesai. Menunggu pembayaran.',
      );
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal menyelesaikan order.',
      );
    }
  }

  Future<void> _onBatalkan() async {
    final alasan = await _promptAlasanBatal();
    if (alasan == null || !mounted) return;
    final provider = context.read<MitraOrderDetailProvider>();
    final ok = await provider.batalkan(alasan);
    if (!mounted) return;
    if (ok) {
      AppSnackBar.showSuccess(context, 'Order dibatalkan.');
      Navigator.of(context).pop();
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal membatalkan order.',
      );
    }
  }

  Future<void> _onConfirmPayment(
    Payment payment, {
    required bool accept,
  }) async {
    final String? rejectionReason;
    if (accept) {
      rejectionReason = null;
      final confirmed = await AppDialog.show(
        context: context,
        title: 'Konfirmasi Pembayaran',
        message:
            'Pastikan pembayaran ${Formatters.rupiah(payment.nominal)} '
            'untuk order ini sudah diterima.',
        confirmLabel: 'Konfirmasi',
      );
      if (!confirmed || !mounted) return;
    } else {
      rejectionReason = await _promptPaymentRejectionReason();
      if (rejectionReason == null || !mounted) return;
    }

    final paymentProvider = context.read<CustomerPaymentProvider>();
    try {
      await paymentProvider.confirmPayment(
        paymentId: payment.id,
        accept: accept,
        rejectionReason: rejectionReason,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        accept
            ? 'Pembayaran dikonfirmasi.'
            : 'Pembayaran ditolak. Pelanggan dapat mengirim ulang pembayaran.',
      );
      await _onRefresh();
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.showError(
        context,
        paymentProvider.actionError?.toString() ??
            'Konfirmasi pembayaran gagal: $error',
      );
    }
  }

  Future<String?> _promptPaymentRejectionReason() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tolak Pembayaran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Alasan penolakan wajib diisi.'),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: controller,
              maxLines: 3,
              maxLength: 200,
              decoration: const InputDecoration(
                hintText: 'Contoh: bukti transfer tidak sesuai',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          AppButton(
            label: 'Tolak Pembayaran',
            variant: AppButtonVariant.danger,
            onPressed: () {
              final reason = controller.text.trim();
              if (reason.isNotEmpty) {
                Navigator.of(dialogContext).pop(reason);
              }
            },
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<String?> _promptAlasanBatal() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan Order'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Alasan pembatalan wajib diisi.'),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Contoh: kendala kendaraan, kondisi darurat',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(null),
            child: const Text('Tidak'),
          ),
          AppButton(
            label: 'Batalkan',
            variant: AppButtonVariant.danger,
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) {
                // Tidak tutup dialog; biarkan user isi.
                return;
              }
              Navigator.of(dialogContext).pop(text);
            },
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _showLocationDialog(String message) async {
    final go = await AppDialog.show(
      context: context,
      title: 'Lokasi Diperlukan',
      message: '$message\n\nBuka pengaturan lokasi sekarang?',
      confirmLabel: 'Buka Pengaturan',
    );
    if (!go || !mounted) return;
    const MitraLocationService().openLocationSettings();
  }

  Future<void> _goToWorkPage() async {
    final order = context.read<MitraOrderDetailProvider>().order;
    if (order == null) return;
    await Navigator.of(context)
        .pushNamed(AppRoutes.mitraWork, arguments: order);
    if (!mounted) return;
    // Setelah kembali dari halaman kerja (T23), segarkan data.
    await _onRefresh();
  }

  Future<void> _goToAdditionalCost() async {
    final order = context.read<MitraOrderDetailProvider>().order;
    if (order == null) return;
    await Navigator.of(context)
        .pushNamed(AppRoutes.additionalCost, arguments: order);
    if (!mounted) return;
    await _onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MitraOrderDetailProvider>();
    final paymentConfirmation = context.watch<CustomerPaymentProvider>();
    final args = ModalRoute.of(context)?.settings.arguments;
    final hasValidArgs = args is OrderPublic || args is Order;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Order'),
        actions: [
          RefreshButton(
            onPressed: _onRefresh,
            isLoading: provider.isRefreshing,
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(provider, paymentConfirmation, hasValidArgs),
      ),
    );
  }

  Widget _buildBody(
    MitraOrderDetailProvider provider,
    CustomerPaymentProvider paymentConfirmation,
    bool hasValidArgs,
  ) {
    if (!hasValidArgs) {
      return ErrorState(
        message: 'Data order tidak tersedia. Kembali ke dashboard.',
        onRetry: () => Navigator.of(context).maybePop(),
      );
    }
    if (provider.state == MitraOrderDetailViewState.loading) {
      return const LoadingState(message: 'Memuat detail order...');
    }
    if (provider.state == MitraOrderDetailViewState.error) {
      return ErrorState(
        message:
            provider.errorMessage ??
            'Gagal memuat detail order. Periksa koneksi Anda.',
        onRetry: () => _onRefresh(),
      );
    }
    if (provider.isModeAmbil) {
      return _buildModeAmbil(provider);
    }
    if (provider.isModeKelola) {
      return _buildModeKelola(provider, paymentConfirmation);
    }
    return const EmptyState(
      icon: Icons.inbox_outlined,
      title: 'Order Tidak Ditemukan',
      message: 'Data order tidak tersedia.',
    );
  }

  // =====================================================================
  // MODE A - Ambil Order
  // =====================================================================
  Widget _buildModeAmbil(MitraOrderDetailProvider provider) {
    final pub = provider.orderPublic!;
    final serviceName = provider.serviceName ?? 'Layanan tidak tersedia';
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _infoCard(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      pub.kodeOrder,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  StatusBadge(status: pub.status),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(serviceName, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.lg),
              _row(
                Icons.calendar_today_outlined,
                'Jadwal',
                Formatters.dateTime(pub.jadwal),
              ),
              _row(Icons.location_on_outlined, 'Kecamatan', pub.kecamatan),
              _row(
                Icons.route_outlined,
                'Jarak dari titik pusat',
                Formatters.distance(pub.jarakPusatKm),
              ),
              _row(
                Icons.payments_outlined,
                'Estimasi Harga',
                Formatters.rupiah(pub.estimasiHarga),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Alamat lengkap, foto lokasi, dan kontak pelanggan akan terlihat '
            'setelah Anda mengambil order.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Ambil Order',
            icon: Icons.play_arrow,
            onPressed: provider.isTakingOrder ? null : _onAmbilOrder,
            isLoading: provider.isTakingOrder,
            fullWidth: true,
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // MODE B - Kelola Order
  // =====================================================================
  Widget _buildModeKelola(
    MitraOrderDetailProvider provider,
    CustomerPaymentProvider paymentConfirmation,
  ) {
    final order = provider.order!;
    final serviceName = provider.serviceName ?? 'Layanan tidak tersedia';
    final kontak = provider.kontak;

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // Info utama
          _infoCard(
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
              Text(serviceName, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.lg),
              _row(
                Icons.calendar_today_outlined,
                'Jadwal',
                Formatters.dateTime(order.jadwal),
              ),
              _row(Icons.location_on_outlined, 'Alamat', order.alamat),
              _row(Icons.map_outlined, 'Kecamatan', order.kecamatan),
              if (order.catatan != null && order.catatan!.trim().isNotEmpty)
                _row(Icons.notes_outlined, 'Catatan', order.catatan!),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Kontak pelanggan
          if (kontak != null) ...[
            _sectionTitle('Kontak Pelanggan'),
            _infoCard(
              children: [
                _row(Icons.person_outline, 'Nama', kontak.nama),
                _row(
                  Icons.phone_outlined,
                  'No HP',
                  kontak.noHp ?? 'Tidak tersedia',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // Rincian harga
          _sectionTitle('Rincian Harga'),
          _infoCard(
            children: [
              _row(
                Icons.receipt_long_outlined,
                'Estimasi',
                Formatters.rupiah(order.estimasiHarga),
              ),
              if (order.biayaJarak > 0)
                _row(
                  Icons.route_outlined,
                  'Biaya jarak',
                  Formatters.rupiah(order.biayaJarak),
                ),
              if (order.biayaTambahan > 0)
                _row(
                  Icons.add_circle_outline,
                  'Biaya tambahan',
                  Formatters.rupiah(order.biayaTambahan),
                ),
              const Divider(height: AppSpacing.xl),
              _row(
                Icons.payments_outlined,
                'Total',
                Formatters.rupiah(order.hargaFinal),
                bold: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Foto order (signed URL)
          if (provider.fotoLokasiSignedUrl != null ||
              provider.fotoSebelumSignedUrl != null ||
              provider.fotoSesudahSignedUrl != null) ...[
            _sectionTitle('Foto Order'),
            _photoRow('Lokasi', provider.fotoLokasiSignedUrl),
            if (provider.fotoSebelumSignedUrl != null)
              _photoRow('Sebelum', provider.fotoSebelumSignedUrl),
            if (provider.fotoSesudahSignedUrl != null)
              _photoRow('Sesudah', provider.fotoSesudahSignedUrl),
            const SizedBox(height: AppSpacing.lg),
          ],

          // Tombol aksi sesuai status
          ..._buildActionButtons(provider, paymentConfirmation, order),

          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  List<Widget> _buildActionButtons(
    MitraOrderDetailProvider provider,
    CustomerPaymentProvider paymentConfirmation,
    Order order,
  ) {
    final busy = provider.isUpdatingStatus || provider.isCancelling;
    final hasBeforePhoto = order.fotoSebelumUrl?.trim().isNotEmpty == true;
    final hasAfterPhoto = order.fotoSesudahUrl?.trim().isNotEmpty == true;
    final buttons = <Widget>[];

    switch (order.status) {
      case OrderStatus.diambilMitra:
        buttons.add(
          AppButton(
            label: 'Mulai Jalan',
            icon: Icons.directions_walk,
            onPressed: busy ? null : _onMulaiJalan,
            isLoading: provider.isUpdatingStatus,
            fullWidth: true,
          ),
        );
        buttons.add(const SizedBox(height: AppSpacing.md));
        buttons.add(
          AppButton(
            label: 'Batalkan Order',
            variant: AppButtonVariant.danger,
            onPressed: busy ? null : _onBatalkan,
            isLoading: provider.isCancelling,
            fullWidth: true,
          ),
        );
        break;
      case OrderStatus.menujuLokasi:
        buttons.add(
          AppButton(
            label: 'Buka Halaman Kerja',
            icon: Icons.camera_alt_outlined,
            onPressed: busy ? null : _goToWorkPage,
            fullWidth: true,
          ),
        );
        buttons.add(const SizedBox(height: AppSpacing.md));
        if (!hasBeforePhoto) {
          buttons.add(
            _workflowHint(
              'Unggah foto sebelum di Halaman Kerja untuk memulai pekerjaan.',
            ),
          );
        } else {
          buttons.add(
            AppButton(
              label: 'Mulai Kerja',
              icon: Icons.cleaning_services_outlined,
              onPressed: busy ? null : _onMulaiKerja,
              isLoading: provider.isUpdatingStatus,
              fullWidth: true,
            ),
          );
        }
        buttons.add(const SizedBox(height: AppSpacing.md));
        buttons.add(
          AppButton(
            label: 'Batalkan Order',
            variant: AppButtonVariant.danger,
            onPressed: busy ? null : _onBatalkan,
            isLoading: provider.isCancelling,
            fullWidth: true,
          ),
        );
        break;
      case OrderStatus.dikerjakan:
        buttons.add(
          AppButton(
            label: 'Buka Halaman Kerja',
            icon: Icons.camera_alt_outlined,
            onPressed: busy ? null : _goToWorkPage,
            fullWidth: true,
          ),
        );
        if (order.persetujuanBiaya == FeeApproval.tidakAda) {
          buttons.add(const SizedBox(height: AppSpacing.md));
          buttons.add(
            AppButton(
              label: 'Ajukan Biaya Tambahan',
              variant: AppButtonVariant.secondary,
              icon: Icons.add_circle_outline,
              onPressed: busy ? null : _goToAdditionalCost,
              fullWidth: true,
            ),
          );
        }
        buttons.add(const SizedBox(height: AppSpacing.md));
        if (!hasAfterPhoto) {
          buttons.add(
            _workflowHint(
              'Unggah foto sesudah di Halaman Kerja sebelum menandai selesai.',
            ),
          );
        } else if (order.persetujuanBiaya == FeeApproval.menunggu) {
          buttons.add(
            _workflowHint(
              'Tunggu keputusan pelanggan atas biaya tambahan sebelum '
              'menandai selesai.',
            ),
          );
        } else {
          buttons.add(
            AppButton(
              label: 'Tandai Selesai',
              icon: Icons.check_circle_outline,
              onPressed: busy ? null : _onTandaiSelesai,
              isLoading: provider.isUpdatingStatus,
              fullWidth: true,
            ),
          );
        }
        break;
      case OrderStatus.menungguPembayaran:
        final payment = provider.payment;
        if (payment == null) {
          buttons.add(
            const Text('Belum ada pembayaran yang dikirim pelanggan.'),
          );
        } else {
          buttons.addAll(
            _buildPaymentVerification(paymentConfirmation, payment),
          );
        }
        break;
      case OrderStatus.selesai:
        buttons.add(
          Text('Order selesai.', style: Theme.of(context).textTheme.bodyMedium),
        );
        break;
      default:
        // Status lain (menunggu_mitra, dibatalkan, kedaluwarsa, dispute):
        // tidak ada aksi mitra di sini.
        buttons.add(
          Text(
            'Tidak ada aksi tersedia untuk status ini.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        );
    }

    return buttons;
  }

  List<Widget> _buildPaymentVerification(
    CustomerPaymentProvider confirmationProvider,
    Payment payment,
  ) {
    final isPending = payment.status == PaymentStatus.menungguVerifikasi;
    final hasProof = payment.buktiUrl?.trim().isNotEmpty == true;
    final isCod = payment.metode == PaymentMethod.cod;
    final canAccept = isCod || hasProof;
    final statusLabel = switch (payment.status) {
      PaymentStatus.menungguVerifikasi => 'Menunggu verifikasi',
      PaymentStatus.lunas => 'Lunas',
      PaymentStatus.ditolak => 'Ditolak',
    };
    final widgets = <Widget>[
      _sectionTitle('Konfirmasi Pembayaran'),
      _infoCard(
        children: [
          _row(
            Icons.account_balance_wallet_outlined,
            'Metode',
            isCod ? 'Tunai (COD)' : 'Transfer',
          ),
          _row(
            Icons.payments_outlined,
            'Nominal',
            Formatters.rupiah(payment.nominal),
          ),
          _row(Icons.fact_check_outlined, 'Status', statusLabel),
          if (payment.alasanTolak case final reason?
              when reason.trim().isNotEmpty)
            _row(Icons.info_outline, 'Alasan penolakan', reason),
        ],
      ),
    ];

    if (!isCod && hasProof) {
      widgets
        ..add(const SizedBox(height: AppSpacing.md))
        ..add(
          MitraPaymentProofCard(
            key: ValueKey(payment.buktiUrl),
            storagePath: payment.buktiUrl!,
          ),
        );
    } else if (!isCod && !hasProof && isPending) {
      widgets
        ..add(const SizedBox(height: AppSpacing.sm))
        ..add(
          _workflowHint(
            'Bukti transfer belum tersedia. Muat ulang sebelum memverifikasi.',
          ),
        );
    }

    if (isPending) {
      widgets
        ..add(const SizedBox(height: AppSpacing.md))
        ..add(
          AppButton(
            label: 'Konfirmasi Pembayaran',
            icon: Icons.check_circle_outline,
            fullWidth: true,
            isLoading: confirmationProvider.isConfirming,
            onPressed: confirmationProvider.isConfirming || !canAccept
                ? null
                : () => _onConfirmPayment(payment, accept: true),
          ),
        )
        ..add(const SizedBox(height: AppSpacing.sm))
        ..add(
          AppButton(
            label: 'Tolak Pembayaran',
            variant: AppButtonVariant.danger,
            fullWidth: true,
            onPressed: confirmationProvider.isConfirming
                ? null
                : () => _onConfirmPayment(payment, accept: false),
          ),
        );
    } else if (payment.status == PaymentStatus.lunas) {
      widgets
        ..add(const SizedBox(height: AppSpacing.sm))
        ..add(
          const Text(
            'Pembayaran telah dikonfirmasi. Order dinyatakan selesai.',
          ),
        );
    } else if (payment.status == PaymentStatus.ditolak) {
      widgets
        ..add(const SizedBox(height: AppSpacing.sm))
        ..add(const Text('Menunggu pelanggan mengirim ulang pembayaran.'));
    }
    return widgets;
  }

  // =====================================================================
  // Komponen kecil
  // =====================================================================
  Widget _workflowHint(String message) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: AppColors.textSecondary),
    ),
  );

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _infoCard({required List<Widget> children}) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  Widget _row(IconData icon, String label, String value, {bool bold = false}) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppSpacing.lg, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xs / 2),
                Text(value, style: style),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoRow(String label, String? signedUrl) {
    if (signedUrl == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.network(
                signedUrl,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppColors.surface,
                  child: Center(child: Text('Foto tidak dapat dimuat')),
                ),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const ColoredBox(
                    color: AppColors.surface,
                    child: Center(child: CircularProgressIndicator()),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

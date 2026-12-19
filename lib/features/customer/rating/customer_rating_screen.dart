import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/refresh_button.dart';
import '../../../models/order.dart';
import '../../../models/rating.dart';
import '../provider/customer_rating_provider.dart';

class CustomerRatingScreen extends StatefulWidget {
  const CustomerRatingScreen({super.key, required this.order});

  final Order order;

  @override
  State<CustomerRatingScreen> createState() => _CustomerRatingScreenState();
}

class _CustomerRatingScreenState extends State<CustomerRatingScreen> {
  final _commentController = TextEditingController();
  late CustomerRatingProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<CustomerRatingProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _provider.load(widget.order.id);
    });
  }

  @override
  void didUpdateWidget(covariant CustomerRatingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id) {
      _commentController.clear();
      _provider.load(widget.order.id);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitRating() async {
    final data = _provider.data;
    final stars = _provider.selectedStars;
    if (data == null || _provider.isSubmitting) {
      return;
    }
    if (!data.canSubmitRating) {
      AppSnackBar.showError(
        context,
        'Rating tidak tersedia untuk pesanan ini.',
      );
      return;
    }
    if (stars == null) {
      AppSnackBar.showError(context, 'Pilih jumlah bintang terlebih dahulu.');
      return;
    }

    final confirmed = await AppDialog.show(
      context: context,
      title: 'Konfirmasi rating',
      message:
          'Kirim rating $stars bintang untuk pesanan '
          '${data.order.kodeOrder}? Rating hanya dapat dikirim satu kali.',
      cancelLabel: 'Kembali',
      confirmLabel: 'Kirim ulasan',
    );
    if (!confirmed || !mounted) {
      return;
    }

    try {
      await _provider.submit(_commentController.text);
      if (mounted) {
        AppSnackBar.showSuccess(context, 'Rating berhasil dikirim.');
      }
    } catch (error) {
      if (mounted) {
        AppSnackBar.showError(context, 'Gagal mengirim rating: $error');
      }
      if (mounted) await _provider.load(widget.order.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerRatingProvider>();
    if (provider.isLoading && provider.data == null) {
      return const Scaffold(
        appBar: _RatingAppBar(),
        body: LoadingState(message: 'Memuat pesanan...'),
      );
    }
    if (provider.data == null) {
      return Scaffold(
        appBar: _RatingAppBar(
          onRefresh: () => provider.load(widget.order.id),
          isRefreshing: provider.isFetching,
        ),
        body: ErrorState(
          message:
              'Gagal memuat pesanan untuk diberi rating: ${provider.loadError}',
          onRetry: () => provider.load(widget.order.id),
        ),
      );
    }

    final data = provider.data!;
    return Scaffold(
      appBar: _RatingAppBar(
        onRefresh: () => provider.load(widget.order.id),
        isRefreshing: provider.isFetching,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _OrderRatingSummary(order: data.order, mitraName: data.mitra?.nama),
          if (provider.loadError != null) ...[
            const SizedBox(height: AppSpacing.md),
            _RefreshError(
              error: provider.loadError!,
              onRetry: () => provider.load(widget.order.id),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (data.rating != null)
            _SubmittedRatingCard(rating: data.rating!)
          else if (data.canSubmitRating)
            _RatingForm(
              selectedStars: provider.selectedStars,
              commentController: _commentController,
              isSubmitting: provider.isSubmitting,
              onSelectStars: provider.setSelectedStars,
              onSubmit: _submitRating,
            )
          else
            const _RatingUnavailable(),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Lihat riwayat pesanan',
            variant: AppButtonVariant.text,
            fullWidth: true,
            icon: Icons.history,
            onPressed: () {
              Navigator.of(context)
                  .pushReplacementNamed<void, void>(AppRoutes.customerHistory);
            },
          ),
        ],
      ),
    );
  }
}

class _RatingAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _RatingAppBar({this.onRefresh, this.isRefreshing = false});

  final VoidCallback? onRefresh;
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) => AppBar(
    title: const Text('Rating & Ulasan'),
    actions: [
      if (onRefresh != null)
        RefreshButton(onPressed: onRefresh!, isLoading: isRefreshing),
    ],
  );

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _OrderRatingSummary extends StatelessWidget {
  const _OrderRatingSummary({required this.order, this.mitraName});

  final Order order;
  final String? mitraName;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(order.kodeOrder, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text('Mitra: ${mitraName ?? 'Belum tersedia'}'),
          Text('Selesai ${Formatters.date(order.updatedAt)}'),
        ],
      ),
    ),
  );
}

class _RatingForm extends StatelessWidget {
  const _RatingForm({
    required this.selectedStars,
    required this.commentController,
    required this.isSubmitting,
    required this.onSelectStars,
    required this.onSubmit,
  });

  final int? selectedStars;
  final TextEditingController commentController;
  final bool isSubmitting;
  final ValueChanged<int> onSelectStars;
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
            'Bagaimana pengalaman Anda?',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var stars = 1; stars <= 5; stars++)
                IconButton(
                  tooltip: 'Beri $stars bintang',
                  onPressed: isSubmitting ? null : () => onSelectStars(stars),
                  icon: Icon(
                    stars <= (selectedStars ?? 0)
                        ? Icons.star
                        : Icons.star_border,
                    color: stars <= (selectedStars ?? 0)
                        ? AppColors.statusWaiting
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    size: AppSpacing.xl,
                  ),
                ),
            ],
          ),
          if (selectedStars != null)
            Text(
              '$selectedStars dari 5 bintang',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Ulasan (opsional)',
            hintText: 'Ceritakan pengalaman Anda',
            controller: commentController,
            maxLines: 4,
            enabled: !isSubmitting,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Kirim rating',
            icon: Icons.send_outlined,
            fullWidth: true,
            isLoading: isSubmitting,
            onPressed: isSubmitting ? null : onSubmit,
          ),
        ],
      ),
    ),
  );
}

class _SubmittedRatingCard extends StatelessWidget {
  const _SubmittedRatingCard({required this.rating});

  final Rating rating;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rating terkirim',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var stars = 1; stars <= 5; stars++)
                Icon(
                  stars <= rating.bintang ? Icons.star : Icons.star_border,
                  color: AppColors.statusWaiting,
                ),
              const SizedBox(width: AppSpacing.sm),
              Text('${rating.bintang}/5'),
            ],
          ),
          if (rating.ulasan != null && rating.ulasan!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(rating.ulasan!),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Rating tidak dapat diubah atau dikirim ulang.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
}

class _RatingUnavailable extends StatelessWidget {
  const _RatingUnavailable();

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(AppSpacing.lg),
      child: Text(
        'Rating hanya tersedia setelah pesanan selesai.',
        textAlign: TextAlign.center,
      ),
    ),
  );
}

class _RefreshError extends StatelessWidget {
  const _RefreshError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.errorContainer,
    child: ListTile(
      title: Text('Gagal memperbarui rating: $error'),
      trailing: IconButton(
        tooltip: 'Coba lagi',
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
      ),
    ),
  );
}

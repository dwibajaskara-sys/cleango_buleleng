import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../models/order.dart';
import '../../../models/rating.dart';
import 'customer_rating_data.dart';

class CustomerRatingScreen extends StatefulWidget {
  const CustomerRatingScreen({
    super.key,
    required this.order,
    required this.dataSource,
  });

  final Order order;
  final CustomerRatingDataSource dataSource;

  @override
  State<CustomerRatingScreen> createState() => _CustomerRatingScreenState();
}

class _CustomerRatingScreenState extends State<CustomerRatingScreen> {
  final _commentController = TextEditingController();
  CustomerRatingData? _ratingData;
  Object? _loadError;
  int? _selectedStars;
  bool _isLoading = true;
  bool _isFetching = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRating());
  }

  @override
  void didUpdateWidget(covariant CustomerRatingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id) {
      _ratingData = null;
      _isLoading = true;
      _selectedStars = null;
      _commentController.clear();
      unawaited(_loadRating());
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadRating() async {
    if (_isFetching || _isSubmitting) {
      return;
    }
    _isFetching = true;
    if (mounted) {
      setState(() {
        _isLoading = _ratingData == null;
        _loadError = null;
      });
    }

    try {
      final ratingData = await widget.dataSource.loadRating(widget.order.id);
      if (mounted) {
        setState(() {
          _ratingData = ratingData;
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

  Future<void> _submitRating() async {
    final data = _ratingData;
    final stars = _selectedStars;
    if (data == null || _isSubmitting) {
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

    setState(() => _isSubmitting = true);
    var shouldReload = false;
    try {
      final rating = await widget.dataSource.submitRating(
        data.order.id,
        stars: stars,
        comment: _commentController.text.trim().isEmpty
            ? null
            : _commentController.text.trim(),
      );
      if (mounted) {
        setState(() {
          _ratingData = CustomerRatingData(
            order: data.order,
            rating: rating,
            mitra: data.mitra,
          );
        });
        AppSnackBar.showSuccess(context, 'Rating berhasil dikirim.');
      }
    } catch (error) {
      shouldReload = true;
      if (mounted) {
        AppSnackBar.showError(context, 'Gagal mengirim rating: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
    if (mounted && shouldReload) {
      await _loadRating();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _ratingData == null) {
      return const Scaffold(
        appBar: _RatingAppBar(),
        body: LoadingState(message: 'Memuat pesanan...'),
      );
    }
    if (_ratingData == null) {
      return Scaffold(
        appBar: const _RatingAppBar(),
        body: ErrorState(
          message: 'Gagal memuat pesanan untuk diberi rating: $_loadError',
          onRetry: () => unawaited(_loadRating()),
        ),
      );
    }

    final data = _ratingData!;
    return Scaffold(
      appBar: const _RatingAppBar(),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _OrderRatingSummary(order: data.order, mitraName: data.mitra?.nama),
          if (_loadError != null) ...[
            const SizedBox(height: AppSpacing.md),
            _RefreshError(
              error: _loadError!,
              onRetry: () => unawaited(_loadRating()),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (data.rating != null)
            _SubmittedRatingCard(rating: data.rating!)
          else if (data.canSubmitRating)
            _RatingForm(
              selectedStars: _selectedStars,
              commentController: _commentController,
              isSubmitting: _isSubmitting,
              onSelectStars: (stars) => setState(() => _selectedStars = stars),
              onSubmit: _submitRating,
            )
          else
            const _RatingUnavailable(),
        ],
      ),
    );
  }
}

class _RatingAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _RatingAppBar();

  @override
  Widget build(BuildContext context) =>
      AppBar(title: const Text('Rating & Ulasan'));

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
          Text('Mitra: ${mitraName ?? 'Mitra CleanGo'}'),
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
                        ? Colors.amber
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    size: 34,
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
                  color: Colors.amber,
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

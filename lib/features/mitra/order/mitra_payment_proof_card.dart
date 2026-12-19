import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../customer/provider/customer_payment_provider.dart';

class MitraPaymentProofCard extends StatefulWidget {
  const MitraPaymentProofCard({super.key, required this.storagePath});

  final String storagePath;

  @override
  State<MitraPaymentProofCard> createState() => _MitraPaymentProofCardState();
}

class _MitraPaymentProofCardState extends State<MitraPaymentProofCard> {
  Uri? _signedUrl;
  Object? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadSignedUrl();
    });
  }

  Future<void> _loadSignedUrl() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final url = await context
          .read<CustomerPaymentProvider>()
          .createPaymentProofSignedUrl(widget.storagePath);
      if (mounted) {
        setState(() {
          _signedUrl = url;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bukti transfer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          AspectRatio(
            aspectRatio: 4 / 3,
            child: switch ((_isLoading, _error, _signedUrl)) {
              (true, _, _) => const Center(child: CircularProgressIndicator()),
              (false, final error?, _) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Bukti transfer gagal dimuat: $error',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Coba lagi',
                    variant: AppButtonVariant.text,
                    icon: Icons.refresh,
                    onPressed: _loadSignedUrl,
                  ),
                ],
              ),
              (false, null, final signedUrl?) => Image.network(
                signedUrl.toString(),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Center(
                  child: AppButton(
                    label: 'Bukti tidak dapat ditampilkan. Coba lagi',
                    variant: AppButtonVariant.text,
                    icon: Icons.refresh,
                    onPressed: _loadSignedUrl,
                  ),
                ),
              ),
              _ => const Center(child: Text('Bukti transfer tidak tersedia.')),
            },
          ),
        ],
      ),
    ),
  );
}

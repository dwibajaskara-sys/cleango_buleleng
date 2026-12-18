import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class RefreshButton extends StatelessWidget {
  const RefreshButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Segarkan',
      onPressed: isLoading ? null : onPressed,
      constraints: const BoxConstraints(
        minWidth: AppSpacing.minTouchTarget,
        minHeight: AppSpacing.minTouchTarget,
      ),
      icon: isLoading
          ? const SizedBox.square(
              dimension: AppSpacing.xl,
              child: CircularProgressIndicator(),
            )
          : const Icon(Icons.refresh),
    );
  }
}

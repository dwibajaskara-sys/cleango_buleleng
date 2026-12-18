import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: AppColors.statusWaitingBackground,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            const Icon(Icons.wifi_off, color: AppColors.statusWaiting),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Anda sedang offline',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.statusWaiting),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

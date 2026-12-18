import 'package:flutter/material.dart';

import '../../models/profile.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.role});

  final ProfileRole role;

  @override
  Widget build(BuildContext context) {
    final label = switch (role) {
      ProfileRole.pelanggan => null,
      ProfileRole.mitra => 'Mitra',
      ProfileRole.admin => 'Admin',
    };

    if (label == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryAction.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.primaryAction,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

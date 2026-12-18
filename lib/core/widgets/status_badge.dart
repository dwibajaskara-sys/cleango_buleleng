import 'package:flutter/material.dart';

import '../../models/order.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  const StatusBadge.unknown({super.key}) : status = null;

  final OrderStatus? status;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: AppSpacing.lg, color: style.color),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              style.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: style.color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  static _StatusStyle _styleFor(OrderStatus? status) {
    if (status == null) {
      return const _StatusStyle(
        label: 'Status tidak dikenal',
        icon: Icons.help_outline,
        color: AppColors.textPrimary,
      );
    }

    return switch (status) {
      OrderStatus.menungguMitra => const _StatusStyle(
        label: 'Menunggu mitra',
        icon: Icons.schedule,
        color: AppColors.statusWaiting,
      ),
      OrderStatus.diambilMitra => const _StatusStyle(
        label: 'Diambil mitra',
        icon: Icons.assignment_turned_in_outlined,
        color: AppColors.statusActive,
      ),
      OrderStatus.menujuLokasi => const _StatusStyle(
        label: 'Menuju lokasi',
        icon: Icons.near_me_outlined,
        color: AppColors.statusActive,
      ),
      OrderStatus.dikerjakan => const _StatusStyle(
        label: 'Sedang dikerjakan',
        icon: Icons.cleaning_services_outlined,
        color: AppColors.statusActive,
      ),
      OrderStatus.menungguPembayaran => const _StatusStyle(
        label: 'Menunggu pembayaran',
        icon: Icons.payments_outlined,
        color: AppColors.statusPayment,
      ),
      OrderStatus.selesai => const _StatusStyle(
        label: 'Selesai',
        icon: Icons.check_circle_outline,
        color: AppColors.statusSuccess,
      ),
      OrderStatus.dibatalkanPelanggan => const _StatusStyle(
        label: 'Dibatalkan pelanggan',
        icon: Icons.cancel_outlined,
        color: AppColors.statusCancelled,
      ),
      OrderStatus.kedaluwarsa => const _StatusStyle(
        label: 'Kedaluwarsa',
        icon: Icons.timer_off_outlined,
        color: AppColors.statusCancelled,
      ),
      OrderStatus.dispute => const _StatusStyle(
        label: 'Dalam sengketa',
        icon: Icons.report_problem_outlined,
        color: AppColors.statusDispute,
      ),
    };
  }
}

class _StatusStyle {
  const _StatusStyle({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;
}

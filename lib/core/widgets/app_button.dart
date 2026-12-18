import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

enum AppButtonVariant { primary, secondary, text, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final buttonChild = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isLoading) ...[
          SizedBox.square(
            dimension: AppSpacing.lg,
            child: CircularProgressIndicator(
              strokeWidth: AppSpacing.xs / 2,
              color: _foregroundColor(context),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ] else if (icon != null) ...[
          Icon(icon, size: AppSpacing.lg),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );

    final button = switch (variant) {
      AppButtonVariant.primary => ElevatedButton(
        onPressed: effectiveOnPressed,
        style: _filledStyle(AppColors.primaryAction),
        child: buttonChild,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: effectiveOnPressed,
        style: _outlinedStyle(context),
        child: buttonChild,
      ),
      AppButtonVariant.text => TextButton(
        onPressed: effectiveOnPressed,
        style: _textStyle(context),
        child: buttonChild,
      ),
      AppButtonVariant.danger => ElevatedButton(
        onPressed: effectiveOnPressed,
        style: _filledStyle(Theme.of(context).colorScheme.error),
        child: buttonChild,
      ),
    };

    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }

  Color _foregroundColor(BuildContext context) => switch (variant) {
    AppButtonVariant.primary || AppButtonVariant.danger => AppColors.background,
    AppButtonVariant.secondary ||
    AppButtonVariant.text => AppColors.primaryAction,
  };

  ButtonStyle _filledStyle(Color backgroundColor) => ElevatedButton.styleFrom(
    backgroundColor: backgroundColor,
    foregroundColor: AppColors.background,
    minimumSize: const Size(0, AppSpacing.minTouchTarget),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    textStyle: AppTypography.button,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.sm),
    ),
  );

  ButtonStyle _outlinedStyle(BuildContext context) => OutlinedButton.styleFrom(
    foregroundColor: Theme.of(context).colorScheme.primary,
    minimumSize: const Size(0, AppSpacing.minTouchTarget),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    textStyle: AppTypography.button,
    side: BorderSide(color: Theme.of(context).colorScheme.primary),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.sm),
    ),
  );

  ButtonStyle _textStyle(BuildContext context) => TextButton.styleFrom(
    foregroundColor: Theme.of(context).colorScheme.primary,
    minimumSize: const Size(0, AppSpacing.minTouchTarget),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    textStyle: AppTypography.button,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.sm),
    ),
  );
}

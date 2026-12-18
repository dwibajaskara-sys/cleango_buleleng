import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.message = 'Memuat...'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.md),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

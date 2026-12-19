import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/app.dart';
import 'package:cleango_buleleng/core/theme/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('uses a light color scheme with accessible primary contrast', () {
      final theme = AppTheme.light;
      final primaryLuminance = theme.colorScheme.primary.computeLuminance();
      final onPrimaryLuminance = theme.colorScheme.onPrimary.computeLuminance();
      final lighter = primaryLuminance > onPrimaryLuminance
          ? primaryLuminance
          : onPrimaryLuminance;
      final darker = primaryLuminance > onPrimaryLuminance
          ? onPrimaryLuminance
          : primaryLuminance;
      final contrastRatio = (lighter + 0.05) / (darker + 0.05);

      expect(theme.brightness, Brightness.light);
      expect(contrastRatio, greaterThanOrEqualTo(4.5));
    });

    testWidgets('keeps the light theme when platform brightness is dark', (
      tester,
    ) async {
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );

      await tester.pumpWidget(const CleanGoApp());

      final appContext = tester.element(find.text('CleanGo Buleleng'));
      expect(Theme.of(appContext).brightness, Brightness.light);
    });
  });
}

import 'package:flutter/material.dart';

class AppTypography {
  const AppTypography._();

  static const headline = TextStyle(fontSize: 22, fontWeight: FontWeight.w700);
  static const title = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
  static const subtitle = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
  static const body = TextStyle(fontSize: 16);
  static const bodySmall = TextStyle(fontSize: 14);
  static const caption = TextStyle(fontSize: 12);
  static const button = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);

  static const textTheme = TextTheme(
    headlineSmall: headline,
    titleLarge: title,
    titleMedium: subtitle,
    bodyLarge: body,
    bodyMedium: bodySmall,
    bodySmall: caption,
    labelLarge: button,
  );
}

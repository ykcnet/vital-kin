import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 間距與圓角常數，避免各處出現魔術數字。
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

abstract final class AppTheme {
  static const Color seed = Color(0xFF00796B);

  /// [elderMode] 供長輩模式使用（F-11：字級 1.5×、按鈕 56dp）。
  static ThemeData build({bool elderMode = false}) {
    final base = ThemeData(
      colorSchemeSeed: seed,
      useMaterial3: true,
      visualDensity: VisualDensity.standard,
    );

    return base.copyWith(
      textTheme:
          elderMode ? _elderTextTheme(base.textTheme) : base.textTheme,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: Size(0, elderMode ? 64 : 48),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: Size(0, elderMode ? 64 : 48),
        ),
      ),
    );
  }

  /// 1.5 倍字級，且最小 20sp（F-11）。
  static TextTheme _elderTextTheme(TextTheme base) {
    TextStyle? scale(TextStyle? style) {
      if (style == null) return null;
      final size = style.fontSize ?? 14;
      return style.copyWith(fontSize: math.max(20, size * 1.5));
    }

    return base.copyWith(
      displayLarge: scale(base.displayLarge),
      displayMedium: scale(base.displayMedium),
      displaySmall: scale(base.displaySmall),
      headlineLarge: scale(base.headlineLarge),
      headlineMedium: scale(base.headlineMedium),
      headlineSmall: scale(base.headlineSmall),
      titleLarge: scale(base.titleLarge),
      titleMedium: scale(base.titleMedium),
      titleSmall: scale(base.titleSmall),
      bodyLarge: scale(base.bodyLarge),
      bodyMedium: scale(base.bodyMedium),
      bodySmall: scale(base.bodySmall),
      labelLarge: scale(base.labelLarge),
      labelMedium: scale(base.labelMedium),
      labelSmall: scale(base.labelSmall),
    );
  }
}

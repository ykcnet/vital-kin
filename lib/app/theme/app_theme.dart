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
}

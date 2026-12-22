import 'package:flutter/material.dart';

import '../time/day_clock.dart';
import 'app_colors.dart';

/// مسافات موحّدة / Shared spacing
abstract final class Gaps {
  static const double xs = 4, s = 8, m = 12, l = 16, xl = 24, xxl = 32;

  /// أقصى عرض للنص على الشاشات العريضة / Widest text column on wide screens
  static const double maxContent = 640;

  /// أصغر هدف لمس / Smallest touch target
  static const double touch = 48;
}

/// خطوط النص الشرعي / Fonts for the religious texts
abstract final class ReadingFonts {
  static const String dhikr = 'naskh';
  static const String quran = 'uthmanic2';
  static const double defaultSize = 24, minSize = 18, maxSize = 40;

  static TextStyle style({
    required double size,
    required Color color,
    bool quranFont = false,
  }) =>
      TextStyle(
        fontFamily: quranFont ? quran : dhikr,
        // خط الآيات أصغر عيناً فيكبر درجتين / The Hafs face runs small
        fontSize: quranFont ? size + 4 : size,
        height: 1.92,
        color: color,
      );
}

abstract final class AppTheme {
  static const String uiFont = 'Kufam';

  static ThemeData of(DayPart period) => _build(
        AppColors.of(period),
        period == DayPart.night ? Brightness.dark : Brightness.light,
      );

  static ThemeData _build(AppColors c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      secondary: c.accent,
      onSecondary: c.onAccent,
      error: isDark ? const Color(0xFFF2B8B5) : const Color(0xFFB3261E),
      onError: isDark ? const Color(0xFF601410) : const Color(0xFFFFFFFF),
      surface: c.background,
      onSurface: c.text,
      onSurfaceVariant: c.muted,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surface,
      outline: c.muted,
      outlineVariant: c.line,
      inverseSurface: c.text,
      onInverseSurface: c.background,
      surfaceTint: Colors.transparent,
    );
    const square = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
    );
    final label = _text(16, 26, c.text, FontWeight.w600);
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      fontFamily: uiFont,
      extensions: [c],
      splashFactory: NoSplash.splashFactory,
      highlightColor: c.track.withValues(alpha: .35),
      textTheme: TextTheme(
        headlineMedium: _text(28, 40, c.text, FontWeight.w600),
        titleLarge: _text(20, 30, c.text, FontWeight.w600),
        bodyLarge: _text(16, 26, c.text),
        bodyMedium: _text(16, 26, c.text),
        bodySmall: _text(13, 20, c.muted),
        labelLarge: label,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: square,
          textStyle: label,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(Gaps.touch, Gaps.touch),
          shape: square,
          textStyle: label,
        ),
      ),
      iconTheme: IconThemeData(color: c.text, size: 24),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: c.surface,
        elevation: 0,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(color: _tabColor(c, states)),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => _text(
            13,
            20,
            _tabColor(c, states),
            states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w400,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.surface,
        indicatorColor: Colors.transparent,
        selectedIconTheme: IconThemeData(color: c.accent),
        unselectedIconTheme: IconThemeData(color: c.muted),
        selectedLabelTextStyle: _text(13, 20, c.accent, FontWeight.w600),
        unselectedLabelTextStyle: _text(13, 20, c.muted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        constraints: const BoxConstraints(maxWidth: Gaps.maxContent),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.text,
        contentTextStyle: _text(16, 26, c.background),
        actionTextColor: c.track,
        shape: square,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: label,
      ),
    );
  }

  static Color _tabColor(AppColors c, Set<WidgetState> states) =>
      states.contains(WidgetState.selected) ? c.accent : c.muted;

  static TextStyle _text(double size, double line, Color color,
          [FontWeight weight = FontWeight.w400]) =>
      TextStyle(
        fontFamily: uiFont,
        fontSize: size,
        height: line / size,
        color: color,
        fontWeight: weight,
        // الخط متغير، فالوزن يُضبط على محوره أيضاً
        // The font is variable, so the weight is set on its axis too
        fontVariations: [FontVariation('wght', weight.value.toDouble())],
      );
}

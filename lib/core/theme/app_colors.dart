import 'package:flutter/material.dart';

import '../time/day_clock.dart';

/// ألوان الواجهة، ولا لون مباشر داخل الشاشات
/// UI colours; screens never use literal colours
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.track,
    required this.line,
  });

  static const AppColors fajr = AppColors(
    background: Color(0xFFE9EDF0),
    surface: Color(0xFFF6F8F9),
    text: Color(0xFF1F2E3A),
    muted: Color(0xFF52626E),
    accent: Color(0xFF3A5F7D),
    onAccent: Color(0xFFF6F8F9),
    track: Color(0xFFBECAD2),
    line: Color(0xFFD5DDE2),
  );

  static const AppColors day = AppColors(
    background: Color(0xFFF5EFE7),
    surface: Color(0xFFFCF9F4),
    text: Color(0xFF263A29),
    muted: Color(0xFF5A6656),
    accent: Color(0xFF41644A),
    onAccent: Color(0xFFFCF9F4),
    track: Color(0xFFCFCFC2),
    line: Color(0xFFE0DBD0),
  );

  static const AppColors evening = AppColors(
    background: Color(0xFFF3E3D3),
    surface: Color(0xFFFBF3EA),
    text: Color(0xFF3B2418),
    muted: Color(0xFF705444),
    accent: Color(0xFFA3481F),
    onAccent: Color(0xFFFBF3EA),
    track: Color(0xFFDDBFA8),
    line: Color(0xFFE5D1BE),
  );

  static const AppColors night = AppColors(
    background: Color(0xFF16211B),
    surface: Color(0xFF1F2D25),
    text: Color(0xFFEDE6D8),
    muted: Color(0xFFA9B5A6),
    accent: Color(0xFF8DB596),
    onAccent: Color(0xFF16211B),
    track: Color(0xFF3B4C41),
    line: Color(0xFF2D3D33),
  );

  static AppColors of(DayPart period) => switch (period) {
        DayPart.fajr => fajr,
        DayPart.day => day,
        DayPart.evening => evening,
        DayPart.night => night,
      };

  final Color background;
  final Color surface;
  final Color text;
  final Color muted;
  final Color accent;
  final Color onAccent;

  /// مربعات لم تمتلئ بعد / Squares not filled yet
  final Color track;

  /// الفواصل / Separators
  final Color line;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      text: mix(text, other.text),
      muted: mix(muted, other.muted),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      track: mix(track, other.track),
      line: mix(line, other.line),
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;

  TextTheme get texts => Theme.of(this).textTheme;
}

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// يلبس الشاشات التي لم يُعد تصميمها الألوان الجديدة بأدوارها القديمة
/// Gives not-yet-redesigned screens the new colours in their old roles
///
/// تلك الشاشات تستعمل `surface` للتمييز و`canvasColor` للنص فوقه، ونحوهما.
/// يُحذف هذا الملف مع آخر شاشة قديمة.
/// Those screens use `surface` as the accent, `canvasColor` for text on it, and
/// so on. This file goes away with the last old screen.
class LegacyTheme extends StatelessWidget {
  const LegacyTheme({super.key, required this.child});

  final Widget child;

  static ThemeData of(BuildContext context) {
    final base = Theme.of(context);
    final c = context.colors;
    return ThemeData(
      extensions: [c],
      colorScheme: ColorScheme(
        brightness: base.brightness,
        primary: c.background,
        onPrimary: c.background,
        secondary: c.surface,
        onSecondary: c.text,
        error: c.accent,
        onError: c.accent,
        surface: c.accent,
        onSurface: c.accent,
        primaryContainer: c.background,
        inversePrimary: c.text,
      ),
      primaryColor: c.background,
      primaryColorLight: c.text,
      primaryColorDark: c.text,
      dividerColor: c.track,
      highlightColor: c.accent.withValues(alpha: .3),
      scaffoldBackgroundColor: c.background,
      canvasColor: c.onAccent,
      hoverColor: c.track.withValues(alpha: .3),
      hintColor: c.background,
      focusColor: c.accent,
      secondaryHeaderColor: c.text,
      cardColor: c.background,
      dividerTheme: DividerThemeData(color: c.track),
      textSelectionTheme: TextSelectionThemeData(
        selectionColor: c.accent.withValues(alpha: .3),
        selectionHandleColor: c.accent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Theme(data: of(context), child: child);
}

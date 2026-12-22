import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// ألوان نص الشاشات القديمة / Text colours of the old screens
class ColorStyle {
  ColorStyle(this.context);

  final BuildContext context;

  Color greenTextColor() => context.colors.text;

  Color whiteTextColor() => context.colors.onAccent;
}

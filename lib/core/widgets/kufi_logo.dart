import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/motion.dart';
import 'kufi_logo_cells.dart';

/// شعار «أذكاري» تمتلئ مربعاته بقدر ما اكتمل
/// The wordmark, its squares filling with progress
class KufiLogo extends StatelessWidget {
  const KufiLogo({super.key, required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: KufiLogoPainter.columns / KufiLogoPainter.rows,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: progress),
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 600),
          curve: Curves.easeOut,
          builder: (_, value, __) =>
              CustomPaint(painter: KufiLogoPainter(value, colors)),
        ),
      ),
    );
  }
}

/// رسام الشعار، للشاشات ولصورة المشاركة / Paints it on screens and images
class KufiLogoPainter extends CustomPainter {
  KufiLogoPainter(this.progress, this.colors);

  static const int columns = 20;
  static const int rows = 9;

  final double progress;
  final AppColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / columns;
    final filled = (progress.clamp(0, 1) * kufiLogoCells.length).round();
    final empty = Paint()..color = colors.muted.withValues(alpha: .55);
    final text = Paint()..color = colors.text;
    final accent = Paint()..color = colors.accent;
    for (final (i, (x, y, isAccent)) in kufiLogoCells.indexed) {
      final isFilled = i < filled;
      // تتداخل المربعات الممتلئة قليلاً فلا تظهر بينها شعرة
      // Filled squares overlap slightly so no hairline shows between them
      final side = cell * (isFilled ? 1.05 : .34);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset((x + .5) * cell, (y + .5) * cell),
          width: side,
          height: side,
        ),
        isFilled ? (isAccent ? accent : text) : empty,
      );
    }
  }

  @override
  bool shouldRepaint(KufiLogoPainter old) =>
      old.progress != progress || old.colors != colors;
}

import 'package:flutter/widgets.dart';

/// أيقونات التبويبات المربعة من لغة الشعار
/// The tabs' square icons, drawn in the wordmark's language
enum TabIcon {
  today([(4, 4, 16, 16), (8, 8, 8, 8)]),
  library([(4, 5, 7, 14), (13, 5, 7, 14)]),
  wird([
    (4, 4, 4, 4),
    (10, 4, 4, 4),
    (16, 4, 4, 4),
    (4, 10, 4, 4),
    (10, 10, 4, 4),
    (4, 16, 4, 4),
  ]),
  settings(
    [(13, 5.5, 4, 5), (7, 13.5, 4, 5)],
    [(4, 8, 9), (17, 8, 3), (4, 16, 3), (11, 16, 9)],
  );

  const TabIcon(this.boxes, [this.lines = const []]);

  /// يمين، أعلى، عرض، ارتفاع / Left, top, width, height
  final List<(double, double, double, double)> boxes;

  /// بداية أفقية، موضع، طول / Start, y, length
  final List<(double, double, double)> lines;
}

class TabIconView extends StatelessWidget {
  const TabIconView(this.icon, {super.key, required this.color});

  final TabIcon icon;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size.square(24),
        painter: _TabIconPainter(icon, color),
      );
}

class _TabIconPainter extends CustomPainter {
  const _TabIconPainter(this.icon, this.color);

  final TabIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final (x, y, w, h) in icon.boxes) {
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);
    }
    for (final (x, y, length) in icon.lines) {
      canvas.drawLine(Offset(x, y), Offset(x + length, y), paint);
    }
  }

  @override
  bool shouldRepaint(_TabIconPainter old) =>
      old.icon != icon || old.color != color;
}

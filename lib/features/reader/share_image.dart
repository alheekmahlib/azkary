import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/kufi_logo.dart';
import 'reading_session.dart';

/// صورة للذكر بألوان النهار وشعار التطبيق
/// The dhikr as an image, in the day colours under the wordmark
///
/// النص الشرعي عربي دائماً، فما حوله في الصورة عربي أيضاً.
/// The text is always Arabic, so everything around it is too.
abstract final class ShareImage {
  static const double _width = 1080, _margin = 96, _logoWidth = 240;
  static const AppColors _colors = AppColors.day;

  static Future<ui.Image> render(ReadingItem item) async {
    TextPainter block(String text, TextStyle style) => TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.rtl,
        )..layout(maxWidth: _width - _margin * 2);

    TextStyle label(double size, Color color) => TextStyle(
          fontFamily: AppTheme.uiFont,
          fontSize: size,
          height: 1.6,
          color: color,
        );

    // النص الطويل يصغر قليلاً حتى لا تطول الصورة
    // Long texts shrink a little so the image stays shareable
    final size = item.text.length > 420 ? 44.0 : 54.0;
    final blocks = <(TextPainter, double)>[
      if (item.origin case final origin?)
        (block(origin, label(34, _colors.accent)), 24),
      if (item.lead case final lead?)
        (
          block(lead, ReadingFonts.style(size: size - 8, color: _colors.muted)),
          8
        ),
      (
        block(
          item.text,
          ReadingFonts.style(
            size: size,
            color: _colors.text,
            quranFont: item.quranFont,
          ),
        ),
        40
      ),
      if (item.repeat > 1)
        (block(_times(item.repeat), label(34, _colors.accent)), 16),
      if (item.source case final source?)
        (block(_digits(source), label(28, _colors.muted)), 0),
    ];

    const logo = Size(_logoWidth,
        _logoWidth * KufiLogoPainter.rows / KufiLogoPainter.columns);
    final height = _margin +
        blocks.fold(0.0, (sum, b) => sum + b.$1.height + b.$2) +
        72 +
        logo.height +
        _margin;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawRect(
        Rect.fromLTWH(0, 0, _width, height),
        Paint()..color = _colors.background,
      );
    var y = _margin;
    for (final (painter, gap) in blocks) {
      painter.paint(canvas, Offset(_width - _margin - painter.width, y));
      y += painter.height + gap;
      painter.dispose();
    }
    canvas.translate(_width - _margin - logo.width, y + 72);
    KufiLogoPainter(1, _colors).paint(canvas, logo);

    final picture = recorder.endRecording();
    final image = await picture.toImage(_width.toInt(), height.ceil());
    picture.dispose();
    return image;
  }

  static String _digits(Object value) => '$value'.replaceAllMapped(
      RegExp('[0-9]'),
      (m) => String.fromCharCode(0x0660 + m[0]!.codeUnitAt(0) - 0x30));

  static String _times(int count) => switch (count) {
        2 => 'مرتان',
        _ when count % 100 >= 3 && count % 100 <= 10 =>
          '${_digits(count)} مرات',
        _ => '${_digits(count)} مرة',
      };
}

/// مشاركة الذكر كصورة / Share the dhikr as an image
Future<void> shareDhikrImage(ReadingItem item, {Rect? origin}) async {
  final image = await ShareImage.render(item);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/dhikr.png');
  await file.writeAsBytes(bytes!.buffer.asUint8List());
  await SharePlus.instance.share(ShareParams(
    files: [XFile(file.path)],
    sharePositionOrigin: origin,
  ));
}

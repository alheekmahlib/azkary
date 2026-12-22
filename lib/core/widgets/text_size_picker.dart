import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/content/content_repository.dart';
import '../../presentation/controllers/azkary_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// ذكر بالحجم المختار وتحته سلّم المربعات، للترحيب والإعدادات
/// A dhikr at the chosen size over the squares scale; welcome and settings
class TextSizePicker extends StatelessWidget {
  const TextSizePicker({
    super.key,
    this.boxColor,
    this.sampleHeight = 300,
  });

  /// من أذكار الصباح في الحصن / From the morning adhkar
  static const String _sampleId = 'hisn-020';
  static const double _step = 2;

  final Color? boxColor;
  final double sampleHeight;

  @override
  Widget build(BuildContext context) => Obx(() {
        final colors = context.colors;
        final app = AzkaryController.instance;
        final size = app.fontSizeAzkar.value;
        final box = boxColor ?? colors.surface;
        Widget button(IconData icon, String tooltip, double next) => IconButton(
              tooltip: tooltip,
              style: IconButton.styleFrom(
                backgroundColor: box,
                disabledBackgroundColor: box,
                fixedSize: const Size.square(Gaps.touch),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4)),
              ),
              onPressed:
                  next < ReadingFonts.minSize || next > ReadingFonts.maxSize
                      ? null
                      : () => app.saveAzkarFontSize(next),
              icon: Icon(icon),
            );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: sampleHeight,
              width: double.infinity,
              clipBehavior: Clip.hardEdge,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: box,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: Gaps.xl, vertical: 20),
                child: Text(
                  Get.find<ContentRepository>().dhikr(_sampleId)?.text ?? '',
                  textDirection: TextDirection.rtl,
                  style: ReadingFonts.style(size: size, color: colors.text),
                ),
              ),
            ),
            const SizedBox(height: Gaps.xl),
            Row(
              children: [
                button(Icons.remove, 'smaller'.tr, size - _step),
                const SizedBox(width: Gaps.m),
                Expanded(
                  child: ExcludeSemantics(
                    child: Row(
                      children: [
                        for (var s = ReadingFonts.minSize;
                            s <= ReadingFonts.maxSize;
                            s += _step) ...[
                          if (s > ReadingFonts.minSize)
                            const SizedBox(width: Gaps.xs),
                          Expanded(
                            child: Container(
                              height: Gaps.l,
                              color: s <= size ? colors.accent : colors.track,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: Gaps.m),
                button(Icons.add, 'larger'.tr, size + _step),
              ],
            ),
          ],
        );
      });
}

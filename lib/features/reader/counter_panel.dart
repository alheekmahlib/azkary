import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import 'reading_session.dart';

/// مربع يمتلئ / A square that fills
class ProgressSquare extends StatelessWidget {
  const ProgressSquare({super.key, required this.color, this.size});

  final Color color;
  final double? size;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
        width: size,
        height: size,
        color: color,
      );
}

/// مساحة العدّ أسفل الشاشة / The counting area at the bottom
class CounterPanel extends StatelessWidget {
  const CounterPanel({
    super.key,
    required this.item,
    required this.count,
    required this.height,
    required this.onTap,
  });

  final ReadingItem item;
  final int count;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        key: const ValueKey('count-area'),
        excludeFromSemantics: true,
        onTap: onTap,
        child: CounterFace(
          item: item,
          count: count,
          height: height,
          onTap: onTap,
        ),
      );
}

/// العدد ومربعاته، ويلمسه ما حوله / The count and its squares; the parent taps
class CounterFace extends StatelessWidget {
  const CounterFace({
    super.key,
    required this.item,
    required this.count,
    required this.height,
    required this.onTap,
  });

  final ReadingItem item;
  final int count;
  final double height;

  /// لقارئ الشاشة / For screen readers
  final VoidCallback onTap;

  bool get _isDone => count >= item.repeat;

  String get _hint {
    if (_isDone) return 'itemComplete'.tr;
    if (item.repeat == 1) return 'tapWhenRead'.tr;
    final times = counted('times', item.repeat - count);
    return (count == 0 ? 'tapToCount' : 'timesLeft').trParams({'times': times});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      enabled: !_isDone,
      label: 'countAction'.tr,
      value: 'position'.trParams({
        'current': localDigits(count),
        'total': localDigits(item.repeat),
      }),
      hint: _hint,
      onTap: onTap,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(minHeight: height, minWidth: double.infinity),
        child: Padding(
          padding: const EdgeInsets.all(Gaps.l),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: height - 72,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.repeat > 1) ...[
                        Text(
                          localDigits(count == 0 ? item.repeat : count),
                          textScaler: TextScaler.noScaling,
                          style: context.texts.headlineMedium!.copyWith(
                            fontSize: 72,
                            height: 88 / 72,
                            color: count == 0 ? colors.muted : colors.text,
                          ),
                        ),
                        const SizedBox(width: 28),
                      ],
                      _RepeatGrid(repeat: item.repeat, count: count),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Gaps.m),
              Text(
                _hint,
                textAlign: TextAlign.center,
                style: context.texts.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RepeatGrid extends StatelessWidget {
  const _RepeatGrid({required this.repeat, required this.count});

  final int repeat;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isLarge = repeat > 30;
    final columns = isLarge ? 10 : (repeat > 5 ? 5 : repeat);
    final size = isLarge
        ? 8.0
        : repeat == 1
            ? 56.0
            : (repeat > 5 ? 16.0 : 20.0);
    final gap = isLarge ? 3.0 : 6.0;
    return SizedBox(
      width: columns * size + (columns - 1) * gap,
      child: Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (var i = 0; i < repeat; i++)
            ProgressSquare(
              size: size,
              color: i < count ? colors.accent : colors.track,
            ),
        ],
      ),
    );
  }
}

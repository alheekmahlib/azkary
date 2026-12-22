import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../text/local_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import 'app_widgets.dart';

/// يختار وقتاً من لوحة سفلية، ويعيد null إن أُغلقت
/// Picks a time in a bottom sheet; null when dismissed
Future<TimeOfDay?> pickTime(BuildContext context, TimeOfDay initial) =>
    showModalBottomSheet<TimeOfDay>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _TimeSheet(initial),
    );

class _TimeSheet extends StatefulWidget {
  const _TimeSheet(this.initial);

  final TimeOfDay initial;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  static const int _noon = TimeOfDay.hoursPerPeriod;

  late int _hour = widget.initial.hour;
  late int _minute = widget.initial.minute;

  bool get _isPm => _hour >= _noon;

  @override
  Widget build(BuildContext context) {
    final texts = MaterialLocalizations.of(context);
    final format = texts.timeOfDayFormat(
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
    final is12 = hourFormat(of: format) == HourFormat.h;
    final hours = is12 ? _noon : TimeOfDay.hoursPerDay;
    final digits = context.texts.headlineMedium!;

    String two(int value) => localDigits('$value'.padLeft(2, '0'));

    final period = is12
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final pm in const [false, true])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gaps.xs),
                  child: _PeriodButton(
                    label: pm
                        ? texts.postMeridiemAbbreviation
                        : texts.anteMeridiemAbbreviation,
                    selected: _isPm == pm,
                    onTap: () => setState(
                        () => _hour = _hour % _noon + (pm ? _noon : 0)),
                  ),
                ),
            ],
          )
        : null;
    final periodFirst = format == TimeOfDayFormat.a_space_h_colon_mm ||
        Directionality.of(context) == TextDirection.rtl;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
            Gaps.xl, Gaps.m, Gaps.m, Gaps.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader('reminderTime'.tr),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Gaps.m),
              child: Column(
                children: [
                  // الساعة يسار الدقيقة في كل اللغات
                  // Hours sit left of minutes in every language
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      children: [
                        if (periodFirst && period != null) ...[
                          period,
                          const SizedBox(width: Gaps.l),
                        ],
                        Expanded(
                          child: _Wheel(
                            label: 'hour'.tr,
                            count: hours,
                            initial: _hour % hours,
                            text: (i) =>
                                localDigits(is12 && i == 0 ? _noon : i),
                            onChanged: (i) =>
                                _hour = is12 ? i + (_isPm ? _noon : 0) : i,
                          ),
                        ),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: Gaps.m),
                          child: Text(':', style: digits),
                        ),
                        Expanded(
                          child: _Wheel(
                            label: 'minute'.tr,
                            count: TimeOfDay.minutesPerHour,
                            initial: _minute,
                            text: two,
                            onChanged: (i) => _minute = i,
                          ),
                        ),
                        if (!periodFirst && period != null) ...[
                          const SizedBox(width: Gaps.l),
                          period,
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: Gaps.l),
                  FilledButton(
                    onPressed: () => Navigator.pop(
                        context, TimeOfDay(hour: _hour, minute: _minute)),
                    child: Text('done'.tr),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// عجلة أرقام تدور بلا نهاية / An endless wheel of numbers
class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.label,
    required this.count,
    required this.initial,
    required this.text,
    required this.onChanged,
  });

  final String label;
  final int count;
  final int initial;
  final String Function(int index) text;
  final ValueChanged<int> onChanged;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: widget.initial);
  late int _index = widget.initial;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _step(int by) {
    final target = _controller.selectedItem + by;
    if (reduceMotion) return _controller.jumpToItem(target);
    _controller.animateToItem(target,
        duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = context.texts.headlineMedium!;
    final extent = MediaQuery.textScalerOf(context).scale(40) + Gaps.s;
    return Semantics(
      label: widget.label,
      value: widget.text(_index),
      increasedValue: widget.text((_index + 1) % widget.count),
      decreasedValue: widget.text((_index - 1) % widget.count),
      onIncrease: () => _step(1),
      onDecrease: () => _step(-1),
      excludeSemantics: true,
      child: SizedBox(
        height: extent * 3,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: extent,
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            ListWheelScrollView.useDelegate(
              controller: _controller,
              itemExtent: extent,
              physics: const FixedExtentScrollPhysics(),
              // عجلة شبه مستوية تناسب المربعات / Nearly flat, to suit squares
              diameterRatio: 100,
              onSelectedItemChanged: (i) {
                setState(() => _index = i % widget.count);
                widget.onChanged(_index);
              },
              childDelegate: ListWheelChildLoopingListDelegate(
                children: [
                  for (var i = 0; i < widget.count; i++)
                    Center(
                      child: Text(
                        widget.text(i),
                        style: i == _index
                            ? style
                            : style.copyWith(
                                fontSize: 20,
                                color: colors.muted,
                                fontWeight: FontWeight.w400,
                                fontVariations: const [
                                  FontVariation('wght', 400),
                                ],
                              ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodButton extends StatelessWidget {
  const _PeriodButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: selected ? colors.accent : colors.background,
        borderRadius: BorderRadius.circular(4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints:
                const BoxConstraints(minWidth: 56, minHeight: Gaps.touch),
            alignment: Alignment.center,
            width: 56,
            child: Text(
              label,
              style: context.texts.bodyLarge!
                  .copyWith(color: selected ? colors.onAccent : colors.text),
            ),
          ),
        ),
      ),
    );
  }
}

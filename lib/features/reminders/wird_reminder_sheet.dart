import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/time_sheet.dart';
import '../../data/models/wird.dart';
import '../../presentation/controllers/reminder_controller.dart';
import '../../presentation/controllers/reminder_model.dart';
import '../prayers/prayer_controller.dart';

/// «بعد الفجر بـ٢٠ دقيقة» / “20 minutes after Fajr”
String afterPrayerLabel(Reminder reminder) {
  final isEvery = reminder.prayers.length > 1;
  final prayer = isEvery ? 'everyPrayer'.tr : reminder.prayers.first.label;
  return reminder.offset == 0
      ? 'atPrayer'.trParams({'prayer': prayer})
      : 'minutesAfter'.trParams({
          'prayer': prayer,
          'time': counted('minute', reminder.offset),
        });
}

/// موعد تذكير الورد: بعد الصلاة بدقائق، أو وقت ثابت
/// When a wird reminds: minutes after its prayer, or at a set time
Future<void> showWirdReminderSheet(
        BuildContext context, Wird wird, Reminder draft) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _WirdReminderSheet(wird, draft),
    );

class _WirdReminderSheet extends StatefulWidget {
  const _WirdReminderSheet(this.wird, this.current);

  final Wird wird;
  final Reminder current;

  @override
  State<_WirdReminderSheet> createState() => _WirdReminderSheetState();
}

class _WirdReminderSheetState extends State<_WirdReminderSheet> {
  static const int _step = 5;

  late int _offset = widget.current.offset;
  late bool _isFixed = widget.current.isFixed;
  late TimeOfDay _time = widget.current.time;

  Reminder get _draft => Reminder(
        id: -1,
        name: '',
        time: _time,
        prayers: widget.current.prayers,
        offset: _offset,
      );

  /// أذكار ما بعد الصلاة خمس مرات، فلا وقت ثابت لها
  /// The after-prayer adhkar come five times, so no set time fits
  bool get _canBeFixed => widget.current.prayers.length == 1;

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final reminders = ReminderController.instance;
    await reminders.edit(
      await reminders.ensureForWird(widget.wird),
      offset: _offset,
      isFixed: _isFixed,
      time: _time,
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(
              Gaps.xl, Gaps.m, Gaps.m, Gaps.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SheetHeader(widget.wird.title),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: Gaps.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_canBeFixed)
                      for (final isFixed in const [false, true])
                        ChoiceRow(
                          label: (isFixed ? 'atSetTime' : 'withPrayer').tr,
                          selected: _isFixed == isFixed,
                          onTap: () => setState(() => _isFixed = isFixed),
                        ),
                    const SizedBox(height: Gaps.s),
                    if (_isFixed) _timeRow() else _offsetRow(),
                    const SizedBox(height: Gaps.l),
                    FilledButton(
                        onPressed: _save, child: Text('saveReminder'.tr)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _timeRow() => ListRow(
        title: Text('reminderTime'.tr),
        value: timeLabel(context, _time),
        chevron: true,
        divider: false,
        onTap: () async {
          final picked = await pickTime(context, _time);
          if (picked != null) setState(() => _time = picked);
        },
      );

  Widget _offsetRow() {
    final prayer = _canBeFixed
        ? PrayerController.instance.today?.of(widget.current.prayers.first)
        : null;
    Widget button(IconData icon, String tooltip, int next) => IconButton(
          tooltip: tooltip,
          onPressed: next < 0 || next > Reminder.maxOffset
              ? null
              : () => setState(() => _offset = next),
          icon: Icon(icon),
        );
    return Row(
      children: [
        button(Icons.remove, 'fiveEarlier'.tr, _offset - _step),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Column(
              children: [
                Text(afterPrayerLabel(_draft), textAlign: TextAlign.center),
                if (prayer != null)
                  Text(
                    'todayAt'.trParams({
                      'time': timeLabel(
                        context,
                        TimeOfDay.fromDateTime(
                            prayer.add(Duration(minutes: _offset))),
                      ),
                    }),
                    style: context.texts.bodySmall,
                  ),
              ],
            ),
          ),
        ),
        button(Icons.add, 'fiveLater'.tr, _offset + _step),
      ],
    );
  }
}

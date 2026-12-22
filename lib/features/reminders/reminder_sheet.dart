import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/time_sheet.dart';
import '../../presentation/controllers/reminder_controller.dart';
import '../../presentation/controllers/reminder_model.dart';

/// ينشئ تذكيراً حراً أو يعدّله، ويعيد الجديد وحده
/// Creates or edits a free reminder; returns only a newly created one
Future<Reminder?> showReminderSheet(BuildContext context, Reminder? reminder) =>
    showModalBottomSheet<Reminder>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReminderSheet(reminder),
    );

class _ReminderSheet extends StatefulWidget {
  const _ReminderSheet(this.reminder);

  final Reminder? reminder;

  @override
  State<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<_ReminderSheet> {
  static const int _maxName = 60;

  final ReminderController _reminders = ReminderController.instance;
  late final TextEditingController _name =
      TextEditingController(text: widget.reminder?.name);
  late TimeOfDay _time = widget.reminder?.time ?? TimeOfDay.now();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final name = _name.text.trim();
    final reminder = widget.reminder;
    if (reminder == null) {
      navigator.pop(await _reminders.addReminder(name: name, time: _time));
    } else {
      await _reminders.edit(reminder, name: name, time: _time);
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reminder = widget.reminder;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(Gaps.xl, Gaps.m, Gaps.m,
            Gaps.l + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetHeader((reminder == null ? 'newReminder' : 'editReminder').tr),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Gaps.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: Gaps.s),
                  TextField(
                    controller: _name,
                    maxLength: _maxName,
                    textInputAction: TextInputAction.done,
                    style: context.texts.bodyLarge,
                    cursorColor: context.colors.accent,
                    decoration:
                        fieldDecoration(context, hint: 'reminderNameHint'.tr)
                            .copyWith(fillColor: context.colors.background),
                  ),
                  ListRow(
                    title: Text('reminderTime'.tr),
                    value: timeLabel(context, _time),
                    chevron: true,
                    onTap: () async {
                      final picked = await pickTime(context, _time);
                      if (picked != null) setState(() => _time = picked);
                    },
                  ),
                  const SizedBox(height: Gaps.l),
                  FilledButton(
                      onPressed: _save, child: Text('saveReminder'.tr)),
                  if (reminder != null)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: () async {
                        final navigator = Navigator.of(context);
                        await _reminders.delete(reminder);
                        navigator.pop();
                      },
                      child: Text('deleteReminder'.tr),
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

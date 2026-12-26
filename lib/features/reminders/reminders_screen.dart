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
import '../wird/wird_controller.dart';
import 'reminder_sheet.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final ReminderController _reminders = ReminderController.instance;
  final ScrollController _scroll = ScrollController();

  /// رُفض الإذن في هذه الزيارة / Permission was refused during this visit
  bool _refused = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _toggle(Reminder reminder, bool value) async {
    if (!value) return _reminders.disable(reminder);
    if (await _reminders.enable(reminder)) return;
    if (!mounted) return;
    setState(() => _refused = true);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// أوراد لها تذكير أو وقت مقترح / Awrad with a reminder or a suggested time
  Iterable<(Wird, Reminder)> get _awrad => [
        for (final wird in WirdController.instance.all)
          if (_reminders.forWird(wird.id) case final reminder?)
            (wird, reminder)
          else if (Reminder.suggested.containsKey(wird.id))
            (wird, _reminders.draftFor(wird)),
      ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('reminders'.tr)),
        body: ContentWidth(
          child: Obx(() {
            final allowed = _reminders.isAllowed.value;
            final hasEnabled = _reminders.reminders.any((r) => r.isEnabled);
            return ListView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(Gaps.xl, Gaps.m, Gaps.xl,
                  Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
              children: [
                if (!allowed && (hasEnabled || _refused))
                  _Card(
                    title: 'deniedTitle'.tr,
                    text: 'deniedHint'.tr,
                    action: 'openDeviceSettings'.tr,
                    onPressed: _reminders.openSystemSettings,
                    isLive: true,
                  ),
                for (final (wird, reminder) in _awrad)
                  _ReminderRow(
                    title: wird.title,
                    detail: 'everyDay'.tr,
                    time: timeLabel(context, reminder.time),
                    isOn: reminder.isEnabled && allowed,
                    onTap: () => _editTime(wird, reminder),
                    onChanged: (value) => _toggleWird(wird, value),
                  ),
                for (final reminder in _reminders.free)
                  _ReminderRow(
                    title: reminder.name.isEmpty
                        ? 'reminderUnnamed'.tr
                        : reminder.name,
                    detail: 'everyDay'.tr,
                    time: timeLabel(context, reminder.time),
                    isOn: reminder.isEnabled && allowed,
                    onTap: () => showReminderSheet(context, reminder),
                    onChanged: (value) => _toggle(reminder, value),
                  ),
                if (_reminders.canAddFree)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SizedBox(
                      height: 56,
                      child: AddButton(
                        label: 'newReminder'.tr,
                        onPressed: () async {
                          final created =
                              await showReminderSheet(context, null);
                          if (created != null) await _toggle(created, true);
                        },
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: Gaps.m),
                    child: Text(
                      'remindersFull'.trParams({
                        'count': localDigits(ReminderController.maxFree),
                      }),
                      style: context.texts.bodySmall,
                    ),
                  ),
              ],
            );
          }),
        ),
      );

  Future<void> _toggleWird(Wird wird, bool value) async =>
      _toggle(await _reminders.ensureForWird(wird), value);

  Future<void> _editTime(Wird wird, Reminder reminder) async {
    final picked = await pickTime(context, reminder.time);
    if (picked == null) return;
    await _reminders.edit(await _reminders.ensureForWird(wird), time: picked);
  }
}

/// يُلمس لتغيير الموعد، ومفتاحه للتفعيل / Tap to edit; the switch enables
class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.title,
    required this.detail,
    required this.time,
    required this.isOn,
    required this.onTap,
    required this.onChanged,
  });

  final String title;
  final String detail;
  final String time;
  final bool isOn;
  final VoidCallback onTap;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => ListRow(
        minHeight: 76,
        onTap: onTap,
        title: Text(title),
        subtitle: Text(detail, style: context.texts.bodySmall),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              time,
              style: context.texts.titleLarge!.copyWith(
                fontWeight: FontWeight.w400,
                fontVariations: const [FontVariation('wght', 400)],
                color: isOn ? context.colors.text : context.colors.muted,
              ),
            ),
            const SizedBox(width: Gaps.l),
            SquareSwitch(value: isOn, onChanged: onChanged, label: title),
          ],
        ),
      );
}

/// تنبيه أو دعوة، ومعها ما يفعله المستخدم / A notice with what to do about it
class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.text,
    required this.action,
    required this.onPressed,
    this.isLive = false,
  });

  final String title;
  final String text;
  final String action;
  final VoidCallback onPressed;

  /// يُقرأ فور ظهوره / Announced when it appears
  final bool isLive;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Semantics(
          liveRegion: isLive,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: context.texts.titleLarge),
              const SizedBox(height: Gaps.xs),
              Text(
                text,
                style: context.texts.bodyLarge!
                    .copyWith(color: context.colors.muted),
              ),
              const SizedBox(height: Gaps.l),
              FilledButton(
                onPressed: onPressed,
                child: Text(action, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      );
}

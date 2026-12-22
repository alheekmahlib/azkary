import 'package:flutter/material.dart';
import 'package:get/get.dart';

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

  Future<TimeOfDay?> _pickTime(TimeOfDay initial) => pickTime(context, initial);

  /// أوراد الحصن ثم الأوراد ذات الوقت الثابت
  /// The built-in awrad, then custom ones with a fixed time
  List<Wird> get _awrad => [
        for (final wird in WirdController.instance.all)
          if (ReminderController.suggested.containsKey(wird.id) ||
              _reminders.forWird(wird.id) != null)
            wird,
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
                  _DeniedCard(onOpen: _reminders.openSystemSettings),
                Semantics(
                  header: true,
                  child:
                      Text('remindersAwrad'.tr, style: context.texts.bodySmall),
                ),
                for (final wird in _awrad) _wirdRow(wird),
                SectionLabel('remindersOther'.tr),
                for (final reminder in _reminders.free)
                  _ReminderRow(
                    title: reminder.name.isEmpty
                        ? 'reminderUnnamed'.tr
                        : reminder.name,
                    time: reminder.time,
                    isOn: reminder.isEnabled && allowed,
                    onTap: () => showReminderSheet(context, reminder),
                    onChanged: (value) => _toggle(reminder, value),
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SizedBox(
                    height: 56,
                    child: AddButton(
                      label: 'newReminder'.tr,
                      onPressed: () async {
                        final created = await showReminderSheet(context, null);
                        if (created != null) await _toggle(created, true);
                      },
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      );

  Widget _wirdRow(Wird wird) {
    final reminder = _reminders.forWird(wird.id);
    final time = reminder?.time ?? ReminderController.suggested[wird.id]!;
    return _ReminderRow(
      title: wird.title,
      time: time,
      isOn: (reminder?.isEnabled ?? false) && _reminders.isAllowed.value,
      onTap: () async {
        final picked = await _pickTime(time);
        if (picked == null) return;
        await _reminders.edit(await _reminders.ensureForWird(wird),
            time: picked);
      },
      onChanged: (value) async =>
          _toggle(await _reminders.ensureForWird(wird), value),
    );
  }
}

/// يُلمس لتغيير الموعد، ومفتاحه للتفعيل / Tap to edit; the switch enables
class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.title,
    required this.time,
    required this.isOn,
    required this.onTap,
    required this.onChanged,
  });

  final String title;
  final TimeOfDay time;
  final bool isOn;
  final VoidCallback onTap;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => ListRow(
        minHeight: 76,
        onTap: onTap,
        title: Text(title),
        subtitle: Text('everyDay'.tr, style: context.texts.bodySmall),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              timeLabel(context, time),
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

class _DeniedCard extends StatelessWidget {
  const _DeniedCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('deniedTitle'.tr, style: context.texts.titleLarge),
              const SizedBox(height: Gaps.xs),
              Text(
                'deniedHint'.tr,
                style: context.texts.bodyLarge!
                    .copyWith(color: context.colors.muted),
              ),
              const SizedBox(height: Gaps.l),
              FilledButton(
                onPressed: onOpen,
                child:
                    Text('openDeviceSettings'.tr, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      );
}

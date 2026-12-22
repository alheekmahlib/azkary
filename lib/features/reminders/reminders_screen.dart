import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/time_sheet.dart';
import '../../data/models/place.dart';
import '../../data/models/wird.dart';
import '../../presentation/controllers/reminder_controller.dart';
import '../../presentation/controllers/reminder_model.dart';
import '../prayers/prayer_controller.dart';
import '../wird/wird_controller.dart';
import 'reminder_sheet.dart';
import 'wird_reminder_sheet.dart';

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

  /// أوراد لها صلاة أو تذكير / Awrad with a prayer or a reminder
  Iterable<(Wird, Reminder)> get _awrad => [
        for (final wird in WirdController.instance.all)
          if (_reminders.forWird(wird.id) case final reminder?)
            (wird, reminder)
          else if (WirdReminder.of(wird) != null)
            (wird, _reminders.draftFor(wird)),
      ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('reminders'.tr)),
        body: ContentWidth(
          child: Obx(() {
            final allowed = _reminders.isAllowed.value;
            final hasEnabled = _reminders.reminders.any((r) => r.isEnabled);
            final place = PrayerController.instance.place.value;
            final following =
                _awrad.where((entry) => _reminders.followsPrayer(entry.$2));
            // ما يتكرر مع كل صلاة بعد ما له موعد واحد
            // What repeats with every prayer comes after single times
            final linked = [
              ...following.where((entry) => entry.$2.prayers.length == 1),
              ...following.where((entry) => entry.$2.prayers.length > 1),
            ];
            final fixed = [
              for (final entry in _awrad)
                if (!_reminders.followsPrayer(entry.$2) &&
                    // بلا مدينة لا وقت لما يتبع الصلاة وحدها
                    // Without a city, what only follows prayers has no time
                    (entry.$2.isFixed ||
                        entry.$2.prayers.isEmpty ||
                        WirdReminder.usual[entry.$1.id]?.prayers.length == 1))
                  entry,
            ];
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
                if (place == null)
                  _Card(
                    title: 'withPrayerTitle'.tr,
                    text: 'withPrayerHint'.tr,
                    action: 'chooseCity'.tr,
                    onPressed: () => Get.toNamed(AppRoutes.place),
                  )
                else ...[
                  _PlaceRow(place),
                  if (linked.isNotEmpty) SectionLabel('withPrayer'.tr),
                  for (final (wird, reminder) in linked)
                    _linkedRow(wird, reminder, allowed),
                ],
                SectionLabel('atSetTime'.tr),
                for (final (wird, reminder) in fixed)
                  _ReminderRow(
                    title: wird.title,
                    detail: 'everyDay'.tr,
                    time: timeLabel(context, reminder.time),
                    isOn: reminder.isEnabled && allowed,
                    onTap: () => _editFixed(wird, reminder),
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

  Widget _linkedRow(Wird wird, Reminder reminder, bool allowed) => _ReminderRow(
        title: wird.title,
        detail: afterPrayerLabel(reminder),
        time: reminder.prayers.length > 1
            ? 'timesADay'
                .trParams({'count': localDigits(reminder.prayers.length)})
            : timeLabel(context, _reminders.timeOf(reminder)),
        isOn: reminder.isEnabled && allowed,
        onTap: () => showWirdReminderSheet(context, wird, reminder),
        onChanged: (value) => _toggleWird(wird, value),
      );

  Future<void> _toggleWird(Wird wird, bool value) async =>
      _toggle(await _reminders.ensureForWird(wird), value);

  /// مع مدينة يمكن أن يعود إلى الصلاة، ودونها الوقت وحده
  /// With a city it may follow the prayer again; without one, only a time
  Future<void> _editFixed(Wird wird, Reminder reminder) async {
    if (reminder.isFixed && PrayerController.instance.place.value != null) {
      return showWirdReminderSheet(context, wird, reminder);
    }
    final picked = await pickTime(context, reminder.time);
    if (picked == null) return;
    await _reminders.edit(await _reminders.ensureForWird(wird), time: picked);
  }
}

/// المدينة وطريقة الحساب / The city and its calculation method
class _PlaceRow extends StatelessWidget {
  const _PlaceRow(this.place);

  final Place place;

  @override
  Widget build(BuildContext context) => ListRow(
        minHeight: 64,
        divider: false,
        onTap: () => Get.toNamed(AppRoutes.prayerTimes),
        title: Row(
          children: [
            Icon(Icons.location_on_outlined, color: context.colors.text),
            const SizedBox(width: Gaps.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(place.title),
                  Text(
                    'method_${PrayerController.instance.method.name}'.tr,
                    style: context.texts.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        trailing: Text(
          'change'.tr,
          style:
              context.texts.labelLarge!.copyWith(color: context.colors.accent),
        ),
      );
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

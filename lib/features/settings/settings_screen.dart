import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/text_size_picker.dart';
import '../../data/storage/settings_repository.dart';
import '../../presentation/controllers/appearance_controller.dart';
import '../../presentation/controllers/azkary_controller.dart';
import '../../presentation/controllers/reminder_controller.dart';
import '../../presentation/screens/local_notification/local_notification.dart';
import '../prayers/prayer_controller.dart';
import '../today/hijri_controller.dart';
import 'settings_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const Map<String, String> _languages = {
    'ar': 'العربية',
    'en': 'English',
    'es': 'Español',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: ContentWidth(
            child: ListView(
              key: const PageStorageKey('settings'),
              padding: const EdgeInsets.all(Gaps.xl).copyWith(top: Gaps.l),
              children: [
                Semantics(
                  header: true,
                  child: Text('tabSettings'.tr,
                      style: context.texts.headlineMedium),
                ),
                const SizedBox(height: Gaps.l),
                Text('appearance'.tr, style: context.texts.bodySmall),
                const SizedBox(height: Gaps.s),
                const _PaletteStrip(),
                const SizedBox(height: Gaps.xs),
                const _AppearanceChoices(),
                SectionLabel('readingAndReminders'.tr),
                const _ReadingRows(),
                SectionLabel('theApp'.tr),
                Obx(() => ListRow(
                      title: Text('language'.tr),
                      value: _languages[AzkaryController
                          .instance.initialLang.value?.languageCode],
                      chevron: true,
                      onTap: () => _showLanguages(context),
                    )),
                Obx(() => ListRow(
                      title: Text('hijriAdjust'.tr),
                      value: _hijriValue(
                          HijriController.instance.adjustment.value),
                      chevron: true,
                      onTap: () => _showSheet(
                          context, 'hijriAdjust'.tr, const _HijriAdjuster()),
                    )),
                _link('sendFeedback', AppRoutes.feedback),
                Obx(() {
                  final unread =
                      LocalNotificationsController.instance.unreadCount;
                  return ListRow(
                    title: Text('announcements'.tr),
                    value: unread == 0 ? null : localDigits(unread),
                    chevron: true,
                    onTap: () => Get.toNamed(AppRoutes.announcements),
                  );
                }),
                _link('aboutApp', AppRoutes.about),
              ],
            ),
          ),
        ),
      );

  static String _hijriValue(int days) => days == 0
      ? 'hijriNoShift'.tr
      : (days > 0 ? 'hijriAhead' : 'hijriBehind')
          .trParams({'days': counted('day', days.abs())});

  Widget _link(String key, String route) => ListRow(
        title: Text(key.tr),
        chevron: true,
        onTap: () => Get.toNamed(route),
      );

  Future<void> _showLanguages(BuildContext context) => _showSheet(
        context,
        'language'.tr,
        Builder(
          builder: (sheet) => Column(
            children: [
              for (final MapEntry(key: code, value: name) in _languages.entries)
                ChoiceRow(
                  label: name,
                  selected: Get.locale?.languageCode == code,
                  onTap: () {
                    Navigator.pop(sheet);
                    AzkaryController.instance.changeLocale(code);
                  },
                ),
            ],
          ),
        ),
      );
}

Future<void> _showSheet(BuildContext context, String title, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(
              Gaps.xl, Gaps.m, Gaps.m, Gaps.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SheetHeader(title),
              Padding(
                padding:
                    const EdgeInsetsDirectional.only(top: Gaps.s, end: Gaps.m),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );

/// ألوان أقسام اليوم الأربعة / The four time-of-day colours
class _PaletteStrip extends StatelessWidget {
  const _PaletteStrip();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          height: 40,
          clipBehavior: Clip.antiAlias,
          foregroundDecoration: BoxDecoration(
            // لتظهر حدود لون الليل فوق خلفية الليل
            // Keeps the night swatch visible on the night background
            border: Border.all(color: context.colors.track),
            borderRadius: BorderRadius.circular(4),
          ),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(4)),
          child: Row(
            children: [
              for (final color in [
                AppColors.fajr.accent,
                AppColors.day.accent,
                AppColors.evening.accent,
                AppColors.night.background,
              ])
                Expanded(
                    child: ColoredBox(
                        color: color, child: const SizedBox.expand())),
            ],
          ),
        ),
      );
}

class _AppearanceChoices extends StatelessWidget {
  const _AppearanceChoices();

  @override
  Widget build(BuildContext context) => Obx(() {
        final controller = AppearanceController.instance;
        const labels = {
          AppearanceMode.auto: 'appearanceAuto',
          AppearanceMode.system: 'appearanceSystem',
          AppearanceMode.day: 'appearanceDay',
          AppearanceMode.night: 'appearanceNight',
        };
        return Column(
          children: [
            for (final MapEntry(key: mode, value: label) in labels.entries)
              ChoiceRow(
                label: label.tr,
                detail: mode == AppearanceMode.auto
                    ? 'appearanceAutoHint'.tr
                    : null,
                selected: controller.mode.value == mode,
                onTap: () => controller.setMode(mode),
              ),
          ],
        );
      });
}

class _ReadingRows extends StatelessWidget {
  const _ReadingRows();

  @override
  Widget build(BuildContext context) => Obx(() {
        final settings = SettingsController.instance;
        final enabled = ReminderController.instance.enabledCount;
        return Column(
          children: [
            ListRow(
              title: Text('textSize'.tr),
              value: localDigits(
                  AzkaryController.instance.fontSizeAzkar.value.round()),
              chevron: true,
              onTap: () => _showSheet(
                context,
                'textSize'.tr,
                TextSizePicker(
                  boxColor: context.colors.background,
                  sampleHeight: 220,
                ),
              ),
            ),
            _SwitchRow(
              label: 'haptics'.tr,
              value: settings.haptics.value,
              onChanged: settings.setHaptics,
            ),
            ListRow(
              title: Text('reminders'.tr),
              value: enabled == 0
                  ? 'remindersOff'.tr
                  : 'remindersOn'.trParams({'count': localDigits(enabled)}),
              chevron: true,
              onTap: () => Get.toNamed(AppRoutes.reminders),
            ),
            ListRow(
              title: Text('prayerTimes'.tr),
              value: PrayerController.instance.place.value?.title ??
                  'chooseCity'.tr,
              chevron: true,
              onTap: () => Get.toNamed(AppRoutes.prayerTimes),
            ),
            _SwitchRow(
              label: 'wirdStats'.tr,
              value: settings.showStats.value,
              onChanged: settings.setShowStats,
            ),
          ],
        );
      });
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: ListRow(
          title: Text(label),
          onTap: () => onChanged(!value),
          trailing: SquareSwitch(value: value, onChanged: onChanged),
        ),
      );
}

/// تعديل التاريخ الهجري مع معاينة نتيجته / Hijri shift with its result
class _HijriAdjuster extends StatelessWidget {
  const _HijriAdjuster();

  @override
  Widget build(BuildContext context) => Obx(() {
        final hijri = HijriController.instance;
        final days = hijri.adjustment.value;
        const max = SettingsRepository.maxHijriAdjustment;
        final date = hijri.date;
        Widget button(IconData icon, String tooltip, int next) => IconButton(
              tooltip: tooltip,
              onPressed:
                  next.abs() > max ? null : () => hijri.setAdjustment(next),
              icon: Icon(icon),
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('hijriAdjustHint'.tr, style: context.texts.bodySmall),
            const SizedBox(height: Gaps.m),
            Row(
              children: [
                button(Icons.remove, 'hijriEarlier'.tr, days - 1),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      children: [
                        Text(
                          '${localDigits(date.hDay)} '
                          '${'hijriMonth_${date.hMonth}'.tr} '
                          '${localDigits(date.hYear)}',
                          textAlign: TextAlign.center,
                          style: context.texts.titleLarge,
                        ),
                        Text(SettingsScreen._hijriValue(days),
                            style: context.texts.bodySmall),
                      ],
                    ),
                  ),
                ),
                button(Icons.add, 'hijriLater'.tr, days + 1),
              ],
            ),
          ],
        );
      });
}

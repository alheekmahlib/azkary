import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/kufi_logo.dart';
import '../../data/content/content_repository.dart';
import '../../data/models/wird.dart';
import '../../presentation/controllers/reminder_controller.dart';
import '../wird/wird_controller.dart';
import 'daily_dhikr.dart';
import '../prayers/prayer_controller.dart';
import 'hijri_controller.dart';
import 'occasion_strip.dart';

/// ورد هذه الساعة وما بقي من أوراد اليوم
/// The wird of this hour, and the rest of the day's
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: ContentWidth(
            child: Column(
              children: [
                const _Header(),
                Expanded(
                  child: ListView(
                    key: const PageStorageKey('today'),
                    padding:
                        const EdgeInsets.fromLTRB(Gaps.xl, Gaps.m, Gaps.xl, 20),
                    children: const [
                      _CurrentWird(),
                      OccasionStrip(),
                      SizedBox(height: 20),
                      _Others(),
                      SizedBox(height: 20),
                      _DailyDhikr(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Padding(
        padding:
            const EdgeInsetsDirectional.fromSTEB(Gaps.xl, Gaps.m, Gaps.m, 0),
        child: Row(
          children: [
            Expanded(
              child: Obx(() {
                final hijri = HijriController.instance;
                final date = hijri.date;
                final now = WirdController.instance.now;
                final gregorian = MaterialLocalizations.of(context)
                    .formatShortMonthDay(hijri.day.value);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        (hijri.isEve.value ? 'todayEve' : 'todayDate')
                            .trParams({
                          'weekday': 'weekday_${hijri.hijriDay.weekday}'.tr,
                          'day': localDigits(date.hDay),
                          'month': 'hijriMonth_${date.hMonth}'.tr,
                        }),
                        style: context.texts.titleLarge,
                      ),
                    ),
                    Text(
                      'todayMoment'.trParams({
                        'moment': _moment(now).tr,
                        'date': localDigits(gregorian),
                      }),
                      style: context.texts.bodySmall,
                    ),
                  ],
                );
              }),
            ),
            IconButton(
              tooltip: 'reminders'.tr,
              onPressed: () => Get.toNamed(AppRoutes.reminders),
              icon: const Icon(Icons.notifications_none),
            ),
          ],
        ),
      );

  /// قسم اليوم من المواقيت، وإلا فمن الساعة / From prayer times, or the hour
  static String _moment(DateTime now) {
    final times = PrayerController.instance.on(now);
    if (times != null && times.boundsFor(now) != null) {
      return switch (now) {
        _ when now.isBefore(times.fajr) => 'momentLateNight',
        _ when now.isBefore(times.sunrise) => 'momentDawn',
        _ when now.isBefore(times.dhuhr) => 'momentMorning',
        _ when now.isBefore(times.asr) => 'momentNoon',
        _ when now.isBefore(times.maghrib) => 'momentAfternoon',
        _ => 'momentNight',
      };
    }
    return switch (now.hour) {
      < 4 => 'momentLateNight',
      < 7 => 'momentDawn',
      < 12 => 'momentMorning',
      < 15 => 'momentNoon',
      < 19 => 'momentAfternoon',
      _ => 'momentNight',
    };
  }
}

class _CurrentWird extends StatelessWidget {
  const _CurrentWird();

  @override
  Widget build(BuildContext context) => Obx(() {
        final controller = WirdController.instance;
        final wird = controller.current;
        final status = controller.statusOf(wird);
        final muted =
            context.texts.bodyLarge!.copyWith(color: context.colors.muted);
        void open() => openReader(wird.id);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KufiLogo(progress: status.fraction),
            const SizedBox(height: Gaps.xl),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: Gaps.m,
              children: [
                Semantics(
                  header: true,
                  child: Text(wird.title, style: context.texts.headlineMedium),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    status.isStarted
                        ? _position(status.done, status.total)
                        : counted('dhikr', status.total),
                    style: context.texts.titleLarge!.copyWith(
                      fontWeight: FontWeight.w400,
                      fontVariations: const [FontVariation('wght', 400)],
                    ),
                  ),
                ),
              ],
            ),
            Text(
              status.isComplete
                  ? 'wirdDone'.tr
                  : (status.isStarted ? 'wirdNext' : 'wirdStartsWith')
                      .trParams({'words': status.nextWords}),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: muted,
            ),
            const SizedBox(height: Gaps.l),
            status.isComplete
                ? OutlineButton(label: 'readAgain'.tr, onPressed: open)
                : FilledButton(
                    onPressed: open,
                    child: Text((status.isStarted ? 'resume' : 'start').tr),
                  ),
          ],
        );
      });
}

String _position(int current, int total) => 'position'
    .trParams({'current': localDigits(current), 'total': localDigits(total)});

class _Others extends StatelessWidget {
  const _Others();

  @override
  Widget build(BuildContext context) => Obx(() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('otherAwrad'.tr, style: context.texts.bodySmall),
          ),
          const SizedBox(height: Gaps.xs),
          for (final wird in WirdController.instance.others)
            ListRow(
              minHeight: Gaps.touch,
              title: Text(wird.title),
              value: _value(context, wird),
              onTap: () => openReader(wird.id),
            ),
        ],
      ));

  String _value(BuildContext context, Wird wird) {
    final status = WirdController.instance.statusOf(wird);
    if (status.isRepeated) return _position(status.rounds, status.neededRounds);
    if (status.isComplete) return 'wirdCompleted'.tr;
    if (status.isStarted) return _position(status.done, status.total);
    final reminders = ReminderController.instance;
    final reminder = reminders.forWird(wird.id);
    return reminder != null && reminder.isEnabled && reminders.isAllowed.value
        ? timeLabel(context, reminders.timeOf(reminder))
        : counted('dhikr', status.total);
  }
}

class _DailyDhikr extends StatelessWidget {
  const _DailyDhikr();

  @override
  Widget build(BuildContext context) => Obx(() {
        final daily = DailyDhikr.of(
          Get.find<ContentRepository>(),
          HijriController.instance.day.value,
        );
        if (daily == null) return const SizedBox.shrink();
        return Material(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openReader(daily.collectionId, startId: daily.dua.id),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: Gaps.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'dhikrOfTheDay'.trParams({
                      'place':
                          '${daily.surah.name} ${localDigits(daily.dua.ayahs)}',
                    }),
                    style: context.texts.bodySmall,
                  ),
                  const SizedBox(height: Gaps.xs),
                  Text(
                    daily.dua.text,
                    textDirection: TextDirection.rtl,
                    style: ReadingFonts.style(
                      size: 20,
                      color: context.colors.text,
                      quranFont: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      });
}

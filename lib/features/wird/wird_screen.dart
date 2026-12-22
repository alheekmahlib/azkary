import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/kufi_logo.dart';
import '../../data/models/wird.dart';
import '../../presentation/controllers/reminder_controller.dart';
import '../settings/settings_controller.dart';
import '../today/hijri_controller.dart';
import 'hijri_month.dart';
import 'wird_controller.dart';

/// شهر المستخدم وإحصاءاته وأوراده / The user's month, statistics and awrad
class WirdScreen extends StatelessWidget {
  const WirdScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: ContentWidth(
            child: Column(
              children: [
                Container(
                  // العرض كله ليصل الزر إلى الطرف / Full width, so the button
                  // reaches the far end
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                      Gaps.xl, Gaps.l, Gaps.xl, Gaps.s),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(
                        header: true,
                        child: Text('tabWird'.tr,
                            style: context.texts.headlineMedium),
                      ),
                      AddButton(
                        label: 'newWird'.tr,
                        onPressed: () => Get.toNamed(AppRoutes.wirdBuilder),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    key: const PageStorageKey('wird'),
                    padding: const EdgeInsets.fromLTRB(
                        Gaps.xl, Gaps.s, Gaps.xl, Gaps.xl),
                    children: const [_Month(), _Awrad()],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Month extends StatefulWidget {
  const _Month();

  @override
  State<_Month> createState() => _MonthState();
}

class _MonthState extends State<_Month> {
  /// اليوم المختار، وما لم يُختر فهو اليوم / The picked day; today by default
  DateTime? _picked;

  @override
  Widget build(BuildContext context) => Obx(() {
        final wird = WirdController.instance;
        final month = HijriMonth.around(
            wird.day, HijriController.instance.adjustment.value);
        final monthName = 'hijriMonth_${month.month}'.tr;
        var picked = _picked == null ? -1 : month.days.indexOf(_picked!);
        if (picked < 0) picked = month.todayIndex;
        final small = context.texts.bodySmall!;

        String describe(int index) {
          final count = wird.dailyCompletedOn(month.days[index]);
          if (index > month.todayIndex) return 'dayFuture'.tr;
          if (index == month.todayIndex && count == 0) {
            return 'dayNoneYet'.tr;
          }
          return 'dayCompleted_$count'.tr;
        }

        String dated(int index, String separator) =>
            '${localDigits(index + 1)} $monthName$separator${describe(index)}';

        Widget cell(int index) => _DayCell(
              number: index + 1,
              completed: wird.dailyCompletedOn(month.days[index]),
              isToday: index == month.todayIndex,
              isFuture: index > month.todayIndex,
              isPicked: index == picked,
              label: dated(index, '. '),
              onTap: () => setState(() => _picked = month.days[index]),
            );

        final cells = <Widget>[
          for (var i = 0; i < month.leadingBlanks; i++) const SizedBox(),
          for (var i = 0; i < month.days.length; i++) cell(i),
        ];
        while (cells.length % 7 != 0) {
          cells.add(const SizedBox());
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Gaps.m,
              children: [
                Semantics(
                  header: true,
                  child: Text('$monthName ${localDigits(month.year)}',
                      style: context.texts.titleLarge),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(dated(picked, ': '), style: small),
                ),
              ],
            ),
            const SizedBox(height: Gaps.m),
            ExcludeSemantics(
              child: Row(
                children: [
                  // الأحد أولاً / Sunday first
                  for (final day in const [7, 1, 2, 3, 4, 5, 6])
                    Expanded(
                      child: Text('weekdayShort_$day'.tr,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: small),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Gaps.xs),
            for (var row = 0; row < cells.length; row += 7)
              Row(
                children: [
                  for (final cell in cells.sublist(row, row + 7))
                    Expanded(child: cell),
                ],
              ),
            if (SettingsController.instance.showStats.value) _Stats(month),
          ],
        );
      });
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.number,
    required this.completed,
    required this.isToday,
    required this.isFuture,
    required this.isPicked,
    required this.label,
    required this.onTap,
  });

  final int number;
  final int completed;
  final bool isToday;
  final bool isFuture;
  final bool isPicked;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget square(int i) => Container(
          width: 9,
          height: 9,
          color: i < completed && !isFuture
              ? colors.accent
              : isFuture
                  ? colors.line
                  : colors.track,
        );
    return Semantics(
      button: !isFuture,
      selected: isPicked,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: isPicked ? colors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isFuture ? null : onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final start in const [0, 2]) ...[
                  if (start > 0) const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      square(start),
                      const SizedBox(width: 2),
                      square(start + 1),
                    ],
                  ),
                ],
                const SizedBox(height: Gaps.xs),
                Text(
                  localDigits(number),
                  style: context.texts.bodySmall!.copyWith(
                    height: 16 / 13,
                    color: isToday
                        ? colors.accent
                        : isFuture
                            ? colors.muted
                            : colors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats(this.month);

  final HijriMonth month;

  @override
  Widget build(BuildContext context) => Obx(() {
        final wird = WirdController.instance;
        final best = wird.mostCompleted(month.past);
        final (weekDone, weekTotal) = wird.lastWeek;
        Widget stat(String value, String label) => Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value,
                        style: context.texts.headlineMedium!.copyWith(
                          fontWeight: FontWeight.w400,
                          fontVariations: const [FontVariation('wght', 400)],
                        ),
                      ),
                    ),
                    Text(label, style: context.texts.bodySmall),
                  ],
                ),
              ),
            );
        return Container(
          margin: const EdgeInsets.only(top: 20),
          padding: const EdgeInsets.only(top: Gaps.l),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.colors.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  stat(localDigits(wird.activeDays(month.past)), 'statDays'.tr),
                  const SizedBox(width: Gaps.l),
                  stat(localDigits(wird.streak), 'statStreak'.tr),
                  const SizedBox(width: Gaps.l),
                  stat(best?.shortTitle ?? '–', 'statMost'.tr),
                ],
              ),
              // لا يُعرض الصفر، فالإحصاء تشجيع لا محاسبة
              // Zero is never shown: statistics encourage, not blame
              if (weekDone > 0) ...[
                const SizedBox(height: Gaps.m),
                Text(
                  'statWeek'.trParams({
                    'done': localDigits(weekDone),
                    'total': localDigits(weekTotal),
                  }),
                  style: context.texts.bodySmall,
                ),
              ],
            ],
          ),
        );
      });
}

class _Awrad extends StatelessWidget {
  const _Awrad();

  @override
  Widget build(BuildContext context) => Obx(() {
        final wird = WirdController.instance;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionLabel('myAwrad'.tr),
            for (final w in wird.all)
              Row(
                children: [
                  Expanded(
                    child: ListRow(
                      minHeight: 64,
                      onTap: () => openReader(w.id),
                      title: Text(w.title),
                      subtitle: Text(_detail(context, w),
                          style: context.texts.bodySmall),
                      trailing: SizedBox(
                        width: 80,
                        child: KufiLogo(progress: wird.statusOf(w).fraction),
                      ),
                    ),
                  ),
                  if (w.isCustom)
                    IconButton(
                      tooltip: 'editWird'.trParams({'name': w.title}),
                      onPressed: () => Get.toNamed(AppRoutes.wirdBuilder,
                          parameters: {'id': w.id}),
                      icon: Icon(Icons.edit_outlined,
                          size: 20, color: context.colors.muted),
                    ),
                ],
              ),
          ],
        );
      });

  /// «٢٤ ذكراً، بعد الفجر» / Its count and when it is read
  String _detail(BuildContext context, Wird w) {
    final count = counted('dhikr', WirdController.instance.countOf(w));
    final when = w.id == Wird.afterPrayer.id
        ? 'afterEveryPrayer'.tr
        : w.time.isPrayer
            ? 'afterPrayer'.trParams({'prayer': w.time.label})
            : w.time == WirdTime.fixed
                ? switch (ReminderController.instance.forWird(w.id)) {
                    final r? => timeLabel(context, r.time),
                    null => null,
                  }
                : null;
    return when == null
        ? count
        : 'countAndTime'.trParams({'count': count, 'time': when});
  }
}

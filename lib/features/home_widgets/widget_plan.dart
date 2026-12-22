import 'package:get/get.dart';

import '../../core/text/local_text.dart';
import '../../core/time/day_clock.dart';
import '../../data/content/content_repository.dart';
import '../../presentation/controllers/appearance_controller.dart';
import '../today/daily_dhikr.dart';
import '../wird/wird_controller.dart';

/// ما تعرضه الودجت الآن وفي الأيام القادمة، فتتبدل والتطبيق مغلق
/// What the widgets show now and over the coming days, so they keep changing
/// while the app is closed
///
/// يقرؤه `AzkaryWidgets.swift` و`WidgetPlan.kt`، فتُغيَّر المفاتيح في الثلاثة.
/// Read by `AzkaryWidgets.swift` and `WidgetPlan.kt`; keep the keys in step.
abstract final class WidgetPlan {
  /// بعدها يقف الودجت على آخر ما عنده حتى يُفتح التطبيق
  /// After these the widgets stay on their last content until the app opens
  static const int days = 30;

  static Map<String, dynamic> build({
    required WirdController awrad,
    required AppearanceController appearance,
    required ContentRepository content,
    required DateTime now,
  }) {
    final dates = [
      for (var i = 0; i < days; i++) DateTime(now.year, now.month, now.day + i),
    ];
    final starts = [
      now,
      for (final date in dates)
        ...DayClock.startsOn(date).where((time) => time.isAfter(now)),
    ];
    final midnights = [
      now,
      ...dates.skip(1),
    ];
    return {
      'rtl': Get.locale?.languageCode == 'ar',
      'label': 'widgetNow'.tr,
      'wirds': [
        for (final time in starts) _wird(awrad, appearance, time, now),
      ],
      'dhikrs': [
        for (final time in midnights)
          if (DailyDhikr.of(content, DateTime(time.year, time.month, time.day))
              case final daily?)
            {
              'at': time.millisecondsSinceEpoch,
              'place': 'dhikrOfTheDay'.trParams({
                'place': '${daily.surah.name} ${localDigits(daily.dua.ayahs)}',
              }),
              'text': daily.dua.text,
              'url': _url(daily.collectionId, daily.dua.id),
            },
      ],
    };
  }

  static Map<String, dynamic> _wird(WirdController awrad,
      AppearanceController appearance, DateTime time, DateTime now) {
    final wird = WirdController.wirdAt(time);
    // تقدم اليوم لأوراده وحدها، وما بعده يبدأ من جديد
    // Today's progress belongs to today's awrad; later days start afresh
    final status = DayClock.dayOf(time) == DayClock.dayOf(now)
        ? awrad.statusOf(wird)
        : null;
    final isStarted = status?.isStarted ?? false;
    final isComplete = status?.isComplete ?? false;
    return {
      'at': time.millisecondsSinceEpoch,
      'colors': appearance.partAt(time)?.name ?? 'system',
      'title': wird.title,
      'count': isComplete
          ? 'wirdCompleted'.tr
          : isStarted
              ? 'position'.trParams({
                  'current': localDigits(status!.done),
                  'total': localDigits(status.total),
                })
              : counted('dhikr', awrad.countOf(wird)),
      'action': isComplete ? '' : (isStarted ? 'resume' : 'start').tr,
      'progress': status?.fraction ?? 0,
      'url': _url(wird.id),
    };
  }

  // `homeWidget` يميّز به home_widget روابط الودجت
  // home_widget recognises its links by `homeWidget`
  static String _url(String id, [String? startId]) => Uri(
        scheme: 'azkary',
        host: 'read',
        queryParameters: {
          'id': id,
          if (startId != null) 'start': startId,
          'homeWidget': '',
        },
      ).toString();
}

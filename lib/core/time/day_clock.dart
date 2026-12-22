import 'package:get/get.dart';

/// أقسام اليوم التي يتبعها اللون / Parts of the day the colours follow
enum DayPart { fajr, day, evening, night }

/// حدود أقسام يوم واحد / Where one day's parts begin
typedef DayBounds = ({
  DateTime fajr,
  DateTime sunrise,
  DateTime asr,
  DateTime maghrib,
  DateTime isha,
});

/// حساب اليوم وأقسامه من مواقيت الصلاة، وإلا فبساعات ثابتة
/// Day arithmetic from prayer times, or fixed hours without them
abstract final class DayClock {
  /// يبدأ اليوم مع الفجر حتى تُحسب أذكار النوم ليومها
  /// The day starts at dawn, so bedtime adhkar count for the day they end
  static const int startHour = 4;

  static DayBounds? Function(DateTime day)? _bounds;

  /// يزيد حين تتغير الحدود، فتتحدث الألوان والأوراد
  /// Grows when the bounds change so colours and awrad refresh
  static final RxInt changes = 0.obs;

  static void useBounds(DayBounds? Function(DateTime day)? bounds) {
    _bounds = bounds;
    changes.value++;
  }

  static DayBounds? _boundsOf(DateTime time) =>
      _bounds?.call(DateTime(time.year, time.month, time.day));

  static DayPart periodOf(DateTime time) {
    if (_boundsOf(time) case final b?) {
      if (time.isBefore(b.fajr)) return DayPart.night;
      if (time.isBefore(b.sunrise)) return DayPart.fajr;
      if (time.isBefore(b.asr)) return DayPart.day;
      if (time.isBefore(b.isha)) return DayPart.evening;
      return DayPart.night;
    }
    final minutes = time.hour * 60 + time.minute;
    if (minutes < startHour * 60) return DayPart.night;
    if (minutes < 7 * 60) return DayPart.fajr;
    if (minutes < 15 * 60 + 30) return DayPart.day;
    if (minutes < 19 * 60) return DayPart.evening;
    return DayPart.night;
  }

  /// متى تبدأ أقسام يوم بعينه / When each part of a given day begins
  static List<DateTime> startsOn(DateTime day) {
    if (_boundsOf(day) case final b?) return [b.fajr, b.sunrise, b.asr, b.isha];
    DateTime at(int hour, [int minute = 0]) =>
        DateTime(day.year, day.month, day.day, hour, minute);
    return [at(startHour), at(7), at(15, 30), at(19)];
  }

  /// اليوم الذي تُحسب له القراءة / The day a reading counts for
  static DateTime dayOf(DateTime time) {
    final bounds = _boundsOf(time);
    final isBeforeDawn =
        bounds == null ? time.hour < startHour : time.isBefore(bounds.fajr);
    // بالتقويم لا بطرح ساعات، فلا يتأثر بالتوقيت الصيفي
    // By calendar, not by subtracting hours, so DST cannot shift it
    return DateTime(
        time.year, time.month, isBeforeDawn ? time.day - 1 : time.day);
  }

  /// اليوم الهجري يبدأ من المغرب، ويُعرف حين تتوفر المواقيت
  /// The Hijri day starts at Maghrib, known only with prayer times
  static bool isAfterMaghrib(DateTime time) {
    final bounds = _boundsOf(time);
    return bounds != null && !time.isBefore(bounds.maghrib);
  }

  /// مفتاح اليوم مثل `2026-12-21` / Day key such as `2026-12-21`
  static String dayKey(DateTime time) => keyOf(dayOf(time));

  static String keyOf(DateTime day) {
    String two(int n) => '$n'.padLeft(2, '0');
    return '${day.year}-${two(day.month)}-${two(day.day)}';
  }
}

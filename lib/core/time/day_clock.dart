/// أقسام اليوم التي يتبعها اللون / Parts of the day the colours follow
enum DayPart { fajr, day, evening, night }

/// حساب اليوم وأقسامه، دون مواقيت الصلاة حتى المرحلة 5
/// Day arithmetic; prayer times replace the fixed hours in phase 5
abstract final class DayClock {
  /// يبدأ اليوم مع الفجر حتى تُحسب أذكار النوم ليومها
  /// The day starts at dawn, so bedtime adhkar count for the day they end
  static const int startHour = 4;

  static DayPart periodOf(DateTime time) {
    final minutes = time.hour * 60 + time.minute;
    if (minutes < startHour * 60) return DayPart.night;
    if (minutes < 7 * 60) return DayPart.fajr;
    if (minutes < 15 * 60 + 30) return DayPart.day;
    if (minutes < 19 * 60) return DayPart.evening;
    return DayPart.night;
  }

  /// اليوم الذي تُحسب له القراءة / The day a reading counts for
  static DateTime dayOf(DateTime time) => DateTime(
        time.year,
        time.month,
        // بالتقويم لا بطرح ساعات، فلا يتأثر بالتوقيت الصيفي
        // By calendar, not by subtracting hours, so DST cannot shift it
        time.hour < startHour ? time.day - 1 : time.day,
      );

  /// مفتاح اليوم مثل `2026-12-21` / Day key such as `2026-12-21`
  static String dayKey(DateTime time) => keyOf(dayOf(time));

  static String keyOf(DateTime day) {
    String two(int n) => '$n'.padLeft(2, '0');
    return '${day.year}-${two(day.month)}-${two(day.day)}';
  }
}
